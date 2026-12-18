# Jira と GitHub から事実を集める

## Jira

`config.json` の `jiraSite` を cloudId として渡す（通らなければ `getAccessibleAtlassianResources` で cloudId を引く）。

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
| `status` | `status.statusCategory.key`: `new` → `todo`、`indeterminate` → `doing`、`done` → `done`。ただし `done` で `resolution.name` が「declined」なら `dropped`。Jira の大きな状態の変化（ステータスカテゴリが変わったとき。`done` になったときを含む）には必ず合わせる。カテゴリが変わらないあいだは、ボードの `review` / `devin` / `waiting` / `pending` を上書きしない |
| `dependsOn` | `issuelinks` のうち `type.name == "Blocks"` かつ `inwardIssue` があるもの（= このチケットが blocked by）。スプリント外のチケットは入れず、未完了なら `risks` に `risk` として記録する |
| `startedAt` | ボードに値がなく、すでに進行中なら `statuscategorychangedate`。`review` に移っても消さない。リードタイムは、`doing` / `devin` / `review` のあいだこの時刻から数える |
| `progress` | `description` の「受入条件」「受け入れ条件」「Acceptance Criteria」の項目のうち、満たされたものの割合。チェックボックスの `[x]` と、PR・コミット・動作確認の事実から判断する。受け入れ条件がなければ、工程の位置と作業の事実から見積もり、`progressEstimated: true` にする |

## GitHub

PR は、タイトルか本文にチケットのキーか URL を含むもの。

```bash
gh search prs "<キー>" --owner <githubOwner> --json repository,number,url,state,isDraft,title,body --limit 20
```

タイトル・本文にキーが含まれないもの（コメントだけに出てくる PR など）は除く。残った PR は**全件**、PR ごとに詳しく取る。

```bash
gh pr view <url> --json number,title,url,state,isDraft,latestReviews,author
```

- `prs`: PR ごとに `{ repo, number, url, state, isDraft, title, reviewers }`。`state` は `OPEN` → `open`、`MERGED` → `merged`、`CLOSED` → `closed`。`isDraft` はそのまま入れる（ドラフトは `isDraft` が true で `state` が `open` のもの）。
- `reviewers`（PR ごと）: `latestReviews`（著者ごとの最新の**提出済み**レビュー）だけを使う。`APPROVED` → `approved`、`CHANGES_REQUESTED` → `changes`、`COMMENTED` → `commented`。著者の login を `roster.githubLogin` で引いて `{ member, state }` にする。roster にいない人は落とさず `{ login, state }` にする。bot（login が `[bot]` で終わる、`author.is_bot` が true など）は入れない。**レビュー依頼されただけでまだ提出していない人は入れない**（`reviewRequests` は使わない）。
- チケット直下の `reviewers` には書かない（廃止）。
- 状態: オープンでドラフトでない PR があり、レビュー依頼済み → `review`。すべてマージ済みで、チケットの作業が残っていない → `done`。

### githubLogin の推測

roster の人の `githubLogin` が空なら、Jira の担当者（`owner`）とそのチケットの PR の `author.login` を突き合わせて推測する。同じ人が担当する複数のチケットで作成者が一致するなど、はっきりしたときだけ埋め、`githubLoginSource: "inferred"` を付ける。`member add` で登録した値（`githubLoginSource` がない、または `"registered"`）は常に優先で、推測で上書きしない。

## 衝突の見つけ方

自分の PR（またはローカルの変更）が触っているファイルと、スプリント内の他のオープン PR が触っているファイルを比べる。

```bash
gh pr view <url> --json files --jq '.files[].path'
```

同じファイルの、同じ関数・同じクエリ・同じ設定を変えていれば衝突として `risks` に記録する（`kind: conflict`、`tickets` は2件、`resolveWhen` は「どちらかの PR がマージされたら解消」など）。同じファイルでも離れた箇所なら記録しない。
