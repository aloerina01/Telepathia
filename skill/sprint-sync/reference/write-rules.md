# 書いてよい範囲と提案のレベル

## 書いてよい範囲

| 対象 | 自分の人の AI | 他の人の AI | URL の取り込み（`daily` を含む） |
|---|---|---|---|
| 自分の人が担当のチケット | すべてのフィールド | Jira・GitHub の事実だけ | `status: pending` / `waiting`、`depNotes`、`handoff`、`ball` / `ballMore` / `ballAt` |
| 他の人が担当のチケット | Jira・GitHub の事実だけ。問題は `risks` へ（L1） | — | 同上 |
| 他の人のチケットをレビューしたとき | `prs`（レビューは PR の事実として書く）。`facts.md` の「ボール」に従って自分を `ball` から外す | — | — |
| `members/{自分}` | 書かない（`daily` が書く） | — | すべて |
| `risks` | 追加、解消条件を満たしたものの `resolved` 化 | 同左 | 同左 |
| `proposals` | 追加（L3） | 同左 | `adopted` / `declined` で閉じる |
| `decisions` | 作業中に確認した事実の追加（`source: work`） | 同左 | 追加 |
| `sprint/current` | Jira とずれた `goal`・期間の修正、`updatedAt` | 同左 | `lastDailyAt`（`daily` のときだけ）、`members` |
| `settings/team` | 空の `jira.site`・`github.owner` を埋める（`facts.md` の「チームの設定」）。`movedTo` は `rebuild` だけが書く | 同左 | `places`。置き場所が明確に述べられたときだけ |
| `roster` | 自分の行（`member add`）、空の `githubLogin` の推測 | 同左（推測だけ） | — |

- **Jira・GitHub の事実**は、担当者に関係なく、どのメンバーの AI が書いてもよい: `status`、`startedAt`、`prs`（PR ごとの `reviewers` を含む）、実装の型の `stepAt` のうち PR の状態で決まるもの（`step-templates.md` の「PR の事実で決まる工程」）、`ball` / `ballMore` を外すこと（`facts.md` の「ボール」）、衝突（`risks` の `conflict`）、推測した `githubLogin`。取り方は `facts.md` に従う。
- **書いてある根拠から決まる項目**も、どのメンバーの AI が書いてもよい: Jira のチケットの記述・議事録や Slack から分かった `waiting` と `depNotes`、依存先がすべて終わったときの `waiting` の解除（`facts.md` の「依存作業待ち」）、議事録や Slack で明確に依頼された `ball` / `ballMore`（`facts.md` の「ボール」）。
- **判断の項目**は担当者の AI だけが書く: `type`・`steps`・`stepAt`（実装の型の PR の事実で決まる位置を除く）、`progress`・`progressEstimated`、`dependsOn` の追加、その他のメモなど。ただし下の「担当者以外が状態を進めたとき」の機械的な修正は除く。
- スクラムマスターなど担当者以外がまとめて更新することが多い運用も想定する。担当者の AI が `update` しなくても、ボードが矛盾しないようにする。
### 担当者以外が状態を進めたとき

担当者以外の AI が Jira の事実で `status` を変えたとき、判断の項目が状態と矛盾していたら、次のとおり機械的に直す。それ以外の判断の項目は触らない。

| 変えた後の `status` | `stepAt` | `progress` |
|---|---|---|
| `todo` | `-1` | `0` |
| `doing` / `devin` / `review` / `waiting` | 実装の型で `doing` / `review` なら、`step-templates.md` の「PR の事実で決まる工程」。それ以外は `-1` なら `0`（最初の工程）、それ以外はそのまま | 担当者の AI が書いた値でなければ `null`（進捗不明） |
| `done` | `steps.length` | `100` |
| `dropped` | `steps.length` | `null`（進捗バーを出さない） |

`type` と `steps` が空なら `step-templates.md` で選んでよい。担当者の AI が次の `update` で正しい値に直す。

- スコープの変更（チケットの追加・削除・持ち越し）は人が Jira で行う。ボードには Jira の結果を反映するだけ。
- 書き込みに人の承認は要らない。そのかわり、どの書き込みにも `updatedBy` を入れ、`log` を残し、「更新しました」を出力する（`output-format.md`）。

## 提案のレベル

| レベル | 内容 | 置き場所 | 事前確認 |
|---|---|---|---|
| **L0 反映** | Jira・GitHub の事実と、自分の範囲の更新（状態・工程・進捗・PR・依存待ち） | ボード＋「更新しました」 | 不要 |
| **L1 記録** | 見つけた事実（衝突・障壁・リスク） | `risks` | 不要 |
| **L2 提案** | 自分の人への提案（作業順の入れ替え、モックの先出しなど） | セッション内の出力だけ | 条件つき |
| **L3 提案** | チームやスコープへの提案 | `proposals`（次のデイリーで扱う） | 条件つき |

L2 と L3 は、次のどれかに当てはまるときだけ出す。

- スプリントゴールの達成に影響する
- 誰かがいま待っている、または1営業日以内に待つことになる
- 衝突を見つけた

L3 は1セッションに1件まで。同じ内容の提案が `open` のまま残っているあいだは、重ねて出さない。

## 判断を記録しない場面

`pending`、`waiting`、受け渡し、不在のメモは、**議事録や Slack で人が明確に話した・書いたときだけ**書く（`waiting` は Jira のチケットの記述も根拠にしてよい）。話者がはっきりしない、言い切っていない、といった場合は書かない。付け忘れは許容されるが、誤った記録はボードの信頼を落とす。
