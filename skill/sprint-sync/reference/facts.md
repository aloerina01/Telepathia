# Jira と GitHub から事実を集める

## チームの設定

Jira のサイトと GitHub の org は、ボードの `settings/team` の `jira.site` と `github.owner` に置く（`data-model.md`）。以下の `<jiraSite>` と `<githubOwner>` はこの値。空のときは次の方法で決め、`settings/team` に `merge` で書く（`log` も残す）。

- `jira.site`: Atlassian MCP の `getAccessibleAtlassianResources` の `url` からホスト名（`example.atlassian.net`）を取る。サイトが複数あれば人に聞く。
- `github.owner`: `git remote get-url origin` の org 部分。取れなければ人に聞く。

## Jira

`<jiraSite>` を cloudId として渡す（通らなければ `getAccessibleAtlassianResources` で cloudId を引く）。

### スプリントの枠

```
searchJiraIssuesUsingJql
  jql: project = <キー> AND sprint in openSprints()
  fields: ["*all"]   ← 最初の1回だけ。スプリントのフィールド ID を見つけたら、以降はその ID だけを指定する
```

- スプリントは「値が配列で、要素に `state`・`startDate`・`endDate`・`goal` を持つ」カスタムフィールドに入っている（ID はサイトごとに違う。例: `customfield_10115`）。
- `state: "active"` の要素を使う。`id` → `sprintId`、`boardId` → `jiraBoardId`、`name`、`goal`（未設定なら `null`。改行は複数ゴール）、`startDate` → `start`、`endDate` → `end`。日時は JST に直す。
- 複数のボードの active スプリントが混ざっていたら、件数が多い `boardId` をこのプロジェクトのボードとみなし、`open` の出力で人に示す。

### チケット

1回の JQL でスプリントのチケットを全部取る（`fields`: `summary`, `status`, `issuetype`, `labels`, `assignee`, `issuelinks`, `description`, `statuscategorychangedate`, `resolution`, スプリントのフィールド）。50件を超えたら `nextPageToken` で続きを取る。

| ボードの項目 | 取り方 |
|---|---|
| `title` | `summary` |
| `url` | `https://<jiraSite>/browse/<キー>` |
| `owner` | `assignee.emailAddress` を `roster.jiraEmail` で引く。いなければ `null` |
| `status` | `status.statusCategory.key`: `new` → `todo`、`indeterminate` → `doing`、`done` → `done`。ただし `status.name` か `resolution.name` が「declined」なら `dropped`（このサイトでは declined で閉じても解決状況が「完了」になるため、どちらか一方でよい）。Jira の大きな状態の変化（ステータスカテゴリが変わったとき。`done` になったときを含む）には必ず合わせる。カテゴリが変わらないあいだは、ボードの `review` / `devin` / `waiting` / `pending` を上書きしない |
| `dependsOn` | `issuelinks` のうち `type.name == "Blocks"` かつ `inwardIssue` があるもの（= このチケットが blocked by）。スプリント外のチケットは入れず、未完了なら `risks` に `risk` として記録する。依存の中身（着手できないのか、マージ順だけか）は下の「依存作業待ち」で決める |
| `startedAt` | ボードに値がなく、すでに進行中なら `statuscategorychangedate`。`review` に移っても消さない。リードタイムは、`doing` / `devin` / `review` のあいだこの時刻から数える。前のスプリントから持ち越したチケットは、スプリント開始より前の時刻になるが、そのまま入れる（持ち越しの長さもリードタイムに含める） |
| `progress` | 下の「進捗」に従う |

### 進捗

`progress` は、上から順に見て最初に当てはまったもので決め、どれで決めたかを `progressSource` に入れる。

| 順 | 条件 | `progress` | `progressSource` | 誰が書くか |
|---|---|---|---|---|
| 1 | `done` | `100` | `status` | どの AI でも |
| 2 | `dropped` | `null`（進捗バーを出さない） | `null` | どの AI でも |
| 3 | 議事録や Slack で、人がこのチケットの進捗を明確に話した・書いた | 話された値 | `meeting`（`progressRef` に出どころ） | URL の取り込み（`daily.md`） |
| 4 | `description` に「受入条件」「受け入れ条件」「Acceptance Criteria」がある | 満たされた項目の割合。チェックボックスの `[x]` と、PR・コミット・動作確認の事実から判断する | `criteria` | 担当者の AI |
| 5 | `todo` で、紐づく PR がない | `0` | `status` | どの AI でも |
| 6 | それ以外 | 下の「状態から決める進捗」 | `status` | どの AI でも |

- **議事録の値（3）を保つ**: `progressSource` が `meeting` のあいだは、次の議事録や Slack で別の値が話されるか、`done` / `dropped` になるまで、4〜6 で上書きしない。PR の状態が進んでも変えない。値が古くなっていれば、次のデイリーで人が言い直す。
- **受け入れ条件の値（4）**は担当者の AI だけが書く。担当者以外の AI は、`progressSource` が `criteria` の値を変えない。
- `meeting` / `criteria` 以外（`status` か空）のときは、どの AI でも 5・6 で書き直してよい。PR と Jira の事実だけで決まるため。

#### 状態から決める進捗

紐づく PR（マージされずに閉じた PR は数えない）で決める。上から順に見て、最初に当てはまったもの。

| 紐づく PR | `progress` |
|---|---|
| 1つ以上あり、すべてマージ済み | `100` |
| オープンでドラフトでない PR があり、そのすべてに承認（`approved`）があって修正依頼（`changes`）がない | `90` |
| オープンでドラフトでない PR がある | `70` |
| ない、またはドラフトだけ | `30` |

ボードでは `≈70%` のように ≈ 付きで出る（完了の `100` には付かない）。

### 依存作業待ち

`waiting`（依存作業待ち）を付ける根拠は次の3つだけ。どれも、書いてあることを読むだけで決められるので、担当者が誰か、誰が実行しているかに関係なく、どの AI が書いてもよい。

1. **Jira のチケットの記述**: `description` とコメントに、依存先が終わらないと着手できない・進められないと書いてある。
2. **議事録・Slack**（`daily.md` で取り込んだもの）: 人が「〜が終わらないと進められない」と明確に話した・書いた。
3. **`update`**: 担当者の作業の中で、依存先がないと進められないと分かった。

- 「**着手できない**」と読み取れるときだけ `waiting` にする。依存のリンクがあるだけ、依存先が未完了なだけでは付けない（マップの赤い太い矢印でもない、ふつうの依存の矢印として見える）。
- 「着手はすぐできる。マージは〇〇の後」のように**マージ順だけ**が決まっている依存は、状態を変えない。`depNotes` にその依存を `{ "kind": "merge", "text": "<根拠の文面>" }` で書く（`data-model.md`）。ボードでは依存の矢印に「マージ順」の印が付き、マウスを載せると根拠が出る。
- **解除**: `waiting` のチケットの `dependsOn` がすべて `done` か `dropped` になったら、どの AI でも `waiting` を外してよい。外した後の状態は Jira のステータスカテゴリに合わせる（`todo` か `doing`）。

## GitHub

### PR を探す

```bash
gh search prs "<キー>" --owner <githubOwner> --json repository,number,url,state,isDraft,title,body --limit 20
```

検索の結果は候補にすぎない。候補ごとにブランチ名を取り、次の順で紐づけるかを決める。

```bash
gh pr view <url> --json number,title,url,state,isDraft,headRefName,body,latestReviews,reviewRequests,author
```

1. **ブランチ名（`headRefName`）かタイトルにキーがある** → 紐づける。最優先の基準。
2. どちらにもないときは、**本文の冒頭の節**を見る。最初の見出し（「概要」「サマリー」「Summary」「該当チケット」「関連チケット」「チケット」など）の節、または最初の見出しより前の部分にキーか Jira の URL があれば紐づける。その節にキーが複数あれば、そのすべてのチケットに紐づける（書いた人が意図して挙げたものとみなす）。
3. それ以外（本文の途中の「きっかけは〜」「〜で対応」などの言及、コメントだけに出てくるもの）は紐づけない。

### PR ごとの項目

- `prs`: 紐づけた PR ごとに `{ repo, number, url, state, isDraft, title, reviewers }`。`state` は `OPEN` → `open`、`MERGED` → `merged`、`CLOSED` → `closed`。`isDraft` はそのまま入れる（ドラフトは `isDraft` が true で `state` が `open` のもの）。
- `reviewers`（PR ごと）: `latestReviews`（著者ごとの最新の**提出済み**レビュー）だけを使う。`APPROVED` → `approved`、`CHANGES_REQUESTED` → `changes`、`COMMENTED` → `commented`。著者の login を `roster.githubLogin` で引いて `{ member, state }` にする。roster にいない人は落とさず `{ login, state }` にする。bot（login が `[bot]` で終わる、`author.is_bot` が true など）は入れない。レビュー依頼されただけでまだ提出していない人は `reviewers` に入れない。GitHub のレビュー依頼は自動で付くことが多く当てにならないので、`ball` にも使わない。
- チケット直下の `reviewers` には書かない（廃止）。
- 状態: オープンでドラフトでない PR があり、レビュー依頼済み → `review`。すべてマージ済みで、チケットの作業が残っていない → `done`。

### ボール

`ball` は、次に動くよう明確に依頼された人。GitHub のレビュー依頼は使わない（自動で付くことが多く、当てにならない）。

- **付ける**: 議事録や Slack の取り込み（`daily.md`）で、「〇〇さんにレビューを依頼したい」「〇〇さん見てもらえますか」のように、人と依頼がはっきり読み取れたときだけ。roster の id の配列にする。担当者本人は入れない。`ballAt` に出どころの日付を入れる。
- **名前のない依頼**: 「あと1人見てほしい」のように人数だけのときは、`ballMore` にその人数を入れる。`ballAt` も入れる。
- **外す**（GitHub の事実なので、どの AI が書いてもよい）:
  - `ball` の人が、チケットに紐づく PR に `ballAt` 以降にレビューを提出していたら（`latestReviews` の `submittedAt`）、その人を外す。
  - `ballMore` は、`ballAt` 以降に、担当者と `ball` の人以外がレビューを提出した人数だけ減らし、0 になったら `null`。
  - 紐づく PR がすべてマージされた、またはチケットが `done` / `dropped` になったら、`ball` と `ballMore` を `null` にする。
  - 議事録や Slack で、依頼が済んだ・取り消されたと分かったときも外す。
- 全員外れたら `ball` を `null` にし、`ballMore` も `null` なら `ballAt` も `null` にする。
- 「次はこの人が動くはず」のような推測では付けない。

### githubLogin の推測

roster の人の `githubLogin` が空なら、Jira の担当者（`owner`）とそのチケットの PR の `author.login` を突き合わせて推測する。同じ人が担当する複数のチケットで作成者が一致するなど、はっきりしたときだけ埋め、`githubLoginSource: "inferred"` を付ける。`member add` で登録した値（`githubLoginSource` がない、または `"registered"`）は常に優先で、推測で上書きしない。

## 衝突の見つけ方

スプリントのチケットに紐づく**オープンな PR 全件**（ドラフトを含む）の組み合わせで、触っているファイルを比べる。自分の PR だけでなく全員の PR を対象にし、誰が実行しても同じ結果になるようにする。ローカルにまだ PR になっていない変更があれば、それも自分のチケットの分として加える。

```bash
gh pr view <url> --json files --jq '.files[].path'
gh pr diff <url>   # 同じファイルを触っている組だけ、差分の箇所を比べる
```

同じファイルの、同じ関数・同じクエリ・同じ設定を変えていることが**差分で確かめられたときだけ**衝突として `risks` に記録する（`kind: conflict`、`tickets` は2件、`resolveWhen` は「どちらかの PR がマージされたら解消」など）。同じファイルでも離れた箇所なら記録しない。「同じ領域なので衝突しそう」のような推測では記録しない。同じ組の `open` の衝突がすでにあれば重ねない。
