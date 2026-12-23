# ボードのデータモデル

ボードは Claude Artifact の `db` に置く。ページ（`board/index.html`）はこのデータを表示するだけで、書き込みは各メンバーの AI が `claude-artifacts` MCP の `db_*` ツールで行う。

## 書き込みの約束

- 既存ドキュメントへの書き込みには `ifVersion` が要る。直前に `db_get` / `db_list` / `db_query` で読んだ version を渡す。拒否されたら読み直して差分を作り直し、もう一度送る。
- 1回の更新は1回の `db_write` にまとめる（対象の変更＋`log` の追加）。複数 op は全部成功か全部失敗になる。
- `db_write` は1つずつ送る。多くの op を送った後は2秒待つ。
- 日時はすべて ISO 8601、JST（`2026-12-16T14:05:00+09:00`）。書き込むたびに `TZ=Asia/Tokyo date '+%Y-%m-%dT%H:%M:%S+09:00'` を実行して、実際の時刻を入れる。時刻を丸めたり、見積もったりしない。`log` の `at` と id、`updatedAt` は、同じ書き込みでは同じ時刻にする。
- 人を指す値（`owner`、`ball`、`updatedBy.member` など）はすべて `roster` の id（Slack の表示名、`@` なし）。
- 自由記述の本文（`decisions.text` など）に出てくる人は、**Slack 名を優先**する。roster にいる人は roster の id（Slack 名）、roster にいない人は分かれば Slack の表示名、分からなければ出どころに書かれたままの名前。実名と Slack 名の両方が分かっていれば Slack 名にする。
- 書き込んだドキュメントには必ず `updatedAt` と `updatedBy` を入れる。`updatedBy` は `{ "member": "<roster id>", "kind": "ai" | "human" }`。

## コレクション一覧

| パス | 消えるか | 内容 |
|---|---|---|
| `sprint/current` | close で空に戻す | スプリントの枠 |
| `tickets/{Jiraキー}` | close で消す | チケットごとの揮発情報 |
| `members/{roster id}` | close で消す | デイリーで出た一言メモ |
| `risks/{id}` | close で消す | 衝突・障壁・リスク（L1） |
| `proposals/{id}` | close で消す | チームへの提案（L3） |
| `decisions/{id}` | close で消す | スプリントで扱った情報 |
| `log/{id}` | close で消す | 更新履歴 |
| `roster/{roster id}` | **消さない**（rebuild でも引き継ぐ） | 人の対応表 |
| `settings/team` | **消さない**（rebuild でも引き継ぐ） | チームの設定（情報の種類ごとの置き場所など） |

## `sprint/current`

```json
{
  "state": "active",                      // active | closed
  "project": "PAY",                       // Jira プロジェクトキー
  "jiraBoardId": 317,
  "sprintId": 30356,
  "name": "スプリント 24",                 // Jira のスプリント名
  "goal": "有給申請から承認までを、Stagingで通しで触れる状態にする",  // 改行で複数ゴール。未設定は null
  "start": "2026-12-16T16:39:57+09:00",
  "end": "2026-12-23T15:23:35+09:00",
  "days": ["2026-12-16", "2026-12-17", "2026-12-18", "2026-12-21", "2026-12-22", "2026-12-23"],
  "members": ["aoki", "inoue", "ueda", "eto", "kato"],   // メンバー欄の並び順
  "lastDailyAt": "2026-12-17T09:45:00+09:00",            // 直前に `/sprint-sync daily` を実行した時刻。未実施は null
  "updatedAt": "…", "updatedBy": { "member": "eto", "kind": "ai" }
}
```

- `days` は `start` の日付から `end` の日付まで、土日を除いた日付。祝日は扱わない。
- `goal` と期間は Jira が正。`open` / 引数なし / `daily` / `update` のたびに Jira と食い違っていたら Jira に合わせる。

## `tickets/{Jiraキー}`

```json
{
  "key": "PAY-202",
  "title": "承認ワークフローAPIの実装",
  "url": "https://example.atlassian.net/browse/PAY-202",
  "status": "doing",            // todo | doing | review | done | devin | waiting | pending | dropped
  "progress": 50,               // 0〜100。dropped は null（進捗バーを出さない）。決め方は facts.md の「進捗」
  "progressSource": "meeting",  // meeting 議事録や Slack で話された | criteria 受け入れ条件 | status 状態から機械的に決めた（≈ 付きで表示）
  "progressRef": { "date": "2026-12-18", "label": "12/18 デイリー議事録", "url": "https://www.notion.so/…" },   // meeting のときだけ。出どころ
  "owner": "aoki",              // Jira 担当者。未割り当ては null
  "ball": ["ueda"],             // 議事録や Slack で、次に動くよう明確に依頼された人（facts.md の「ボール」）。いなければ null。古いデータは文字列1つのこともある
  "ballMore": 1,                // 「あと1人見てほしい」のように、名前のない依頼の残り人数。なければ null
  "ballAt": "2026-12-22",       // ball / ballMore を付けた出どころの日付。この日以降に提出されたレビューで外す
  "dependsOn": ["PAY-201"],     // このチケットが待つチケット
  "depNotes": {                 // 依存の中身の補足。必要なものだけ
    "PAY-201": { "kind": "merge", "text": "着手はすぐにできる。マージは PAY-201 の後" }   // merge: マージ順だけの依存。text は根拠の文面
  },
  "startedAt": "2026-12-15T09:20:00+09:00",   // 最初に doing になった時刻。リードタイムの起点。review に移っても残す
  "prs": [{
    "repo": "org/app", "number": 812, "url": "…",
    "state": "open",            // open | draft | merged | closed
    "isDraft": false,
    "title": "承認ワークフローAPIを追加",
    "reviewers": [              // レビューを提出した人だけ。approved | changes | commented
      { "member": "aoki", "state": "changes" },
      { "login": "outside-dev", "state": "commented" }
    ]
  }],
  "outputs": [{                 // PR 以外のアウトプット（ドキュメントなど）。議事録や Slack に URL つきで出てきたときだけ
    "title": "承認フロー Design Doc",
    "url": "https://www.notion.so/…",
    "date": "2026-12-18",
    "ref": { "label": "12/18 デイリー議事録", "url": "https://www.notion.so/…" }
  }],
  "handoff": { "to": "ueda", "when": "木 午前", "what": "承認APIのエンドポイント確定版" },  // デイリーで明確に話されたときだけ
  "updatedAt": "…", "updatedBy": { "member": "aoki", "kind": "ai" }
}
```

- `prs` はチケットに紐づく PR 全件。ドラフトは `isDraft` が true で `state` が `open` のもの（ボードでは draft と表示）。
- `reviewers` の `member` は roster の id。roster の `githubLogin` に当たらない人は、落とさずに GitHub の login を `login` に入れる（ボードでは丸い頭文字で表示）。
- チケット直下の `reviewers`（`[{ "member", "state", "at" }]`）は廃止。古いデータの形で、どの PR にも `reviewers` がないときだけボードが表示する。新しく書くときは PR ごとの `reviewers` に入れる。
- `outputs` は、取り込んだ議事録や Slack に、チケットの成果物として URL つきで出てきたものだけを入れる（`daily.md`）。推測したり、Notion や Drive を探したりして足さない。同じ URL は重ねない。
- `type`・`steps`・`stepAt`（工程）と `progressEstimated` は廃止。古いデータに残っていても、ボードは `steps` を無視し、`progressSource` がないときだけ `progressEstimated` を ≈ の判定に使う。新しく書くときは入れない。

状態の決め方:

| 状態 | 付ける条件 |
|---|---|
| `todo` 未着手 | Jira のステータスカテゴリが「To Do」 |
| `doing` 着手中 | Jira が「進行中」で、PR がまだない／レビュー依頼前 |
| `review` レビュー中 | チケットに紐づく PR がオープンで、レビュー依頼済み |
| `done` 完了 | Jira のステータスカテゴリが「完了」、または紐づく PR がすべてマージ済みでチケットの作業が終わった |
| `devin` Devin実行中 | 実装を Devin に渡して、Devin が作業中 |
| `waiting` 依存作業待ち | `dependsOn` に未完了のチケットがあり、それがないと着手できないと、Jira のチケットの記述・議事録や Slack・`update` のどれかで分かった（`facts.md` の「依存作業待ち」）。マージ順だけの依存では付けない。依存先がすべて `done` / `dropped` になったら外す |
| `pending` ペンディング | **取り込んだ議事録や Slack で、人がペンディングと判断したことが明確なときだけ**。付け忘れは許容するが、誤って付けてはいけない |
| `dropped` 取り下げ | Jira のステータスか解決状況が「declined」（ステータスカテゴリは「完了」）。ボードでは完了と同じく終わったものとして扱う（依存の矢印、進行中の件数）。`progress` は `null` にし、ボードでは進捗バーを出さない |

## `members/{roster id}`

```json
{ "note": "明日（木）の午後は不在", "noteDate": "2026-12-16", "updatedAt": "…", "updatedBy": { … } }
```

`/sprint-sync daily` のたびにすべて書き直す。その日のデイリーで明確に話されなかった人は `note` を消す。キャパシティの数値は持たない。

## `risks/{id}`

```json
{
  "kind": "conflict",           // conflict 衝突 | barrier 障壁 | risk リスク
  "tickets": ["PAY-206", "PAY-205"],   // conflict は必ず2件
  "text": "どちらもフォーム設定の保存処理（form_setting_saver.rb）を変更している。",
  "resolveWhen": "PAY-205 か PAY-206 の PR がマージされたら解消",   // 解消の条件
  "status": "open",             // open | resolved
  "resolvedNote": null,
  "raisedBy": { "member": "inoue", "kind": "ai" }, "raisedAt": "…",
  "resolvedAt": null, "updatedAt": "…", "updatedBy": { … }
}
```

- id は `r-` ＋ 日時（`r-20261216-1340`）。
- `barrier` は依存以外の理由で詰まっていること（権限待ち、外部チームの回答待ちなど）。マップのカードに「障壁」が出る。
- 誰でも追加できる（L1）。`resolveWhen` が満たされたと分かった AI が `resolved` にする。

## `proposals/{id}`

```json
{
  "level": "L3",
  "tickets": ["PAY-207", "PAY-204"],
  "text": "PAY-207 のE2Eテストを、通知（PAY-204）を除いた範囲から先に書き始める。",
  "status": "open",             // open（次のデイリーで扱う）| adopted 採用 | declined 見送り
  "closedNote": null,
  "by": { "member": "inoue", "kind": "ai" }, "at": "…",
  "closedAt": null, "updatedAt": "…", "updatedBy": { … }
}
```

`open` → `adopted` / `declined` に変えるのは URL の取り込み（`daily` を含む）だけ。出どころが朝会議事録でも Slack でもよい。採用したら `decisions` にも1件加える。

## `decisions/{id}`（スプリントで扱った情報）

コレクション名は `decisions` のまま、ボードとドキュメントでは「スプリントで扱った情報」と呼ぶ。結論が出たことだけでなく、まだ議論中のことや、AI に任せた作業の中で分かったこと（方針の変更、試して捨てた方針、暗黙の仕様・ルール）も入れる。まだ人の頭の中とログにしかない情報を見えるようにする場所。

```json
{
  "date": "2026-12-16",
  "source": "daily",            // planning | daily | review | meeting | slack | work
  "text": "承認の差し戻しは、申請者に戻さず直前の承認者に戻す。",
  "tickets": ["PAY-203"],
  "status": null,               // 議論中のときだけ "discussing"。結論が出たら null にする
  "ref": [                      // 出どころ。古い順。url は省略可。古いデータは配列でない1件のこともある
    { "label": "12/16 デイリー議事録", "url": "https://www.notion.so/…" }
  ],
  "persist": {                  // 恒久的に残すべき情報のときだけ。議論中のあいだは付けない
    "kind": "spec",             // rule ルール | spec 仕様 | history 歴史的経緯 | design 設計方針 | どれにも当たらないときは日本語のラベル名
    "why": "差し戻し先を申請者と思い込んだ実装をAIが繰り返さないため",   // 残すべき理由。すでに記録されている場所が分かっているときは省く
    "where": "PRDかDesign Docの該当節等",   // 残すべき場所。すでに記録されているなら「すでに〇〇に記載」など
    "status": "open",           // open | recorded 記録済み | declined 見送り
    "note": null                // recorded なら記録先、declined なら見送りの理由
  },
  "at": "…", "updatedBy": { … }
}
```

- `source` の表示名: `planning` スプリントプランニング、`daily` デイリー、`review` スプリントレビュー、`meeting` 臨時ミーティング、`slack` Slack、`work` 作業中に確認。
- ボードのラベルは3つに分かれる。
  - **議論中**（`status: "discussing"`）: 結論がまだ出ていない話題。揮発情報の一種で、close で消える（消す前に close の出力に並べる）。`persist` は付けない。
  - **揮発情報**（`status` も `persist` もない）: このスプリントでのみ有効な情報。close で消える。
  - **恒久的に残すべき情報**（`persist` がある）: AI が今後まちがえないよう恒久的な場所に残すべき情報。close の昇格チェックリストの候補になる。ラベルは `persist.kind`（ルール・仕様・歴史的経緯・設計方針）。
- `persist.kind` が4種類のどれにも当たらないときは、AI がその場で日本語のラベル名を決めて入れてよい（例: `"用語"`）。ボードは予備の色で出す。作ったときは `log` の `why` に、新しい種類を作った理由を書く。
- `status`・`persist` の付け方、`why` / `where` の書き方、議論中の項目に結論が出たときの扱いは `daily.md` にある。
- スプリント中は消さない。

## `settings/team`

```json
{
  "jira": { "site": "example.atlassian.net" },
  "github": { "owner": "example-org" },
  "places": {                   // 情報の種類ごとに、チームが置いている場所
    "rule": "リポジトリの CLAUDE.md",
    "spec": "Notion の PRD",
    "history": null,
    "design": "docs/adr"
  },
  "movedTo": null,              // rebuild で作り直したときだけ、古いボードに入れる
  "updatedAt": "…", "updatedBy": { … }
}
```

- チーム単位の設定。close でも消さない。
- `jira.site` と `github.owner` は、Jira と GitHub から事実を集めるときに使う。空なら、どの AI が決めて書いてもよい（`facts.md` の「チームの設定」）。
- 置き場所は、取り込んだ議事録や Slack で明確に述べられたときだけ書く（`daily.md`）。分からない種類は `null`。
- `movedTo`（`{ "url": …, "slug": …, "at": … }`）は、`rebuild` が古いボードにだけ書く。これがあるボードは使わず、移転先に切り替える（`SKILL.md` の「最初に必ずすること」の3）。新しいボードには写さない。

## `log/{id}`

```json
{
  "at": "2026-12-16T14:05:00+09:00",
  "by": { "member": "aoki", "kind": "ai" },
  "cmd": null,                  // open | daily | close | rebuild のときだけ入れる
  "why": "PAY-202 の PR を出したため",
  "changes": [
    { "target": "PAY-202", "field": "PR", "before": "—", "after": "#812 open" },
    { "target": "PAY-202", "field": "進捗", "before": "≈30%", "after": "≈70%" }
  ]
}
```

- id は `l-` ＋ 日時 ＋ `-` ＋ roster id（`l-20261216-140500-aoki`）。
- `changes` の書き方は「更新しました」の出力と同じ（`output-format.md`）。

## `roster/{roster id}`

```json
{
  "slackName": "aoki",
  "slackId": "U0123ABCD",
  "githubEmail": "aoki@example.com",
  "githubLogin": "aoki-gh",
  "githubLoginSource": "inferred",       // AI が推測したときだけ "inferred"。member add で登録したときは消すか "registered"
  "jiraEmail": "aoki@example.com",
  "avatar": "data:image/png;base64,…",   // 取れなければ null（頭文字で表示）
  "updatedAt": "…", "updatedBy": { … }
}
```

- AI は自分の人を `git config user.email` → `githubEmail` で特定する。見つからなければ `/sprint-sync member add` を案内する。
- PR のレビュワーは `githubLogin` で、Jira の担当者は `jiraEmail` で roster に引き当てる。
- `githubLogin` が空の人は、AI が Jira の担当者と PR の作成者から推測して埋め、`githubLoginSource: "inferred"` を付ける（`facts.md`）。`member add` で登録した値が常に優先で、推測で上書きしない。
- ページの CSP が外部画像を読み込めないため、アイコンは data URI で埋め込む。1件 20KB 以内を目安にする。
