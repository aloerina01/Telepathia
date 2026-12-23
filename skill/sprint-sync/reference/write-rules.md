# 書いてよい範囲と提案のレベル

## 書いてよい範囲

| 対象 | 自分の人の AI | 他の人の AI | URL の取り込み（`daily` を含む） |
|---|---|---|---|
| 自分の人が担当のチケット | すべてのフィールド | Jira・GitHub の事実だけ | `status: pending` / `waiting`、`depNotes`、`handoff`、`ball` / `ballMore` / `ballAt`、議事録や Slack で話された `progress`、`outputs` |
| 他の人が担当のチケット | Jira・GitHub の事実だけ。問題は `risks` へ（L1） | — | 同上 |
| 他の人のチケットをレビューしたとき | `prs`（レビューは PR の事実として書く）。`facts.md` の「ボール」に従って自分を `ball` から外す | — | — |
| `members/{自分}` | 書かない（`daily` が書く） | — | すべて |
| `risks` | 追加、解消条件を満たしたものの `resolved` 化 | 同左 | 同左 |
| `proposals` | 追加（L3） | 同左 | `adopted` / `declined` で閉じる |
| `decisions` | 作業中に分かったことの追加（`source: work`。`update.md` の「作業中に分かったこと」） | 同左 | 追加 |
| `sprint/current` | Jira とずれた `goal`・期間の修正、`updatedAt` | 同左 | `lastDailyAt`（`daily` のときだけ）、`members` |
| `settings/team` | 空の `jira.site`・`github.owner` を埋める（`facts.md` の「チームの設定」）。`movedTo` は `rebuild` だけが書く | 同左 | `places`。置き場所が明確に述べられたときだけ |
| `roster` | 自分の行（`member add`）、空の `githubLogin` の推測 | 同左（推測だけ） | — |

- **Jira・GitHub の事実**は、担当者に関係なく、どのメンバーの AI が書いてもよい: `status`、`startedAt`、`prs`（PR ごとの `reviewers` を含む）、状態から決める `progress`（`facts.md` の「進捗」の1・2・5・6）、`ball` / `ballMore` を外すこと（`facts.md` の「ボール」）、衝突（`risks` の `conflict`）、推測した `githubLogin`。取り方は `facts.md` に従う。
- **書いてある根拠から決まる項目**も、どのメンバーの AI が書いてもよい: Jira のチケットの記述・議事録や Slack から分かった `waiting` と `depNotes`、依存先がすべて終わったときの `waiting` の解除（`facts.md` の「依存作業待ち」）、議事録や Slack で明確に依頼された `ball` / `ballMore`（`facts.md` の「ボール」）、議事録や Slack で話された `progress`（`facts.md` の「進捗」の3）、議事録や Slack に URL つきで出てきた `outputs`（`daily.md`）。
- **判断の項目**は担当者の AI だけが書く: 受け入れ条件から決める `progress`（`facts.md` の「進捗」の4）、`dependsOn` の追加、その他のメモなど。
- スクラムマスターなど担当者以外がまとめて更新することが多い運用も想定する。担当者の AI が `update` しなくても、ボードが矛盾しないようにする。
### 担当者以外が状態を進めたとき

担当者以外の AI が Jira の事実で `status` を変えたときは、`progress` を `facts.md` の「進捗」で決め直す。`progressSource` が `meeting` か `criteria` の値は、`done` / `dropped` になったとき以外は変えない。それ以外の判断の項目は触らない。

- スコープの変更（チケットの追加・削除・持ち越し）は人が Jira で行う。ボードには Jira の結果を反映するだけ。
- 書き込みに人の承認は要らない。そのかわり、どの書き込みにも `updatedBy` を入れ、`log` を残し、「更新しました」を出力する（`output-format.md`）。

## 提案のレベル

| レベル | 内容 | 置き場所 | 事前確認 |
|---|---|---|---|
| **L0 反映** | Jira・GitHub の事実と、自分の範囲の更新（状態・進捗・PR・依存待ち） | ボード＋「更新しました」 | 不要 |
| **L1 記録** | 見つけた事実（衝突・障壁・リスク） | `risks` | 不要 |
| **L2 提案** | 自分の人への提案（作業順の入れ替え、モックの先出しなど） | セッション内の出力だけ | 条件つき |
| **L3 提案** | チームやスコープへの提案 | `proposals`（次のデイリーで扱う） | 条件つき |

L2 と L3 は、次のどれかに当てはまるときだけ出す。

- スプリントゴールの達成に影響する
- 誰かがいま待っている、または1営業日以内に待つことになる
- 衝突を見つけた

L3 は1セッションに1件まで。同じ内容の提案が `open` のまま残っているあいだは、重ねて出さない。

## 判断を記録しない場面

`pending`、`waiting`、受け渡し、不在のメモ、進捗（`progressSource: meeting`）、PR 以外のアウトプット（`outputs`）は、**議事録や Slack で人が明確に話した・書いたときだけ**書く（`waiting` は Jira のチケットの記述も根拠にしてよい。`outputs` は URL が書かれているときだけ）。話者がはっきりしない、言い切っていない、といった場合は書かない。付け忘れは許容されるが、誤った記録はボードの信頼を落とす。
