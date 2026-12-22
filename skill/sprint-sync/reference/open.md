# `/sprint-sync open <Jiraキー> [PJ名] [Notion URL …]`: スプリントを始める

スプリントプランニングの後に、SM かチーフが実行する。Jira のアクティブなスプリントを取り込んでボードを始める。Notion URL にはリファインメントやプランニングの議事録を渡せる。

Jira キーの後の、URL でない引数を PJ名とみなす。PJ名はボードを新しく作るときのタイトルにだけ使う。ボードがすでにあれば使わない。

## 手順

1. **ボードを用意する**
   - `CLAUDE.local.md` の「## Telepathia ボード」に `<Jiraキー>` のボードがあれば、それを使う。
   - なければ新しく作る: `publish_files` で `${CLAUDE_SKILL_DIR}/board/index.html` を `index.html` として公開（タイトルは `SKILL.md` の「ボードのタイトル」）→ `declare_capabilities` で `{ "db": {} }` を宣言 → `install.md` の手順4〜5で、自分の `CLAUDE.local.md` にルールとボードの行を足し、除外を確かめる。
   - `settings/team` の `jira.site` と `github.owner` が空なら、`facts.md` の「チームの設定」の方法で決めて書く。
2. **前のスプリントが残っていないか確かめる**: `sprint/current` が `active` のままなら止めて、「先に `/sprint-sync close` を実行してください」と伝える。
3. **Jira から取り込む**（`facts.md`）: スプリントの枠と、スプリント内のチケット全件。
4. **roster を確かめる**: まず、実行している自分の人が roster にいなければ、`member-add.md` の手順で先に登録する（`log` の `by` や `updatedBy` に roster の id を入れるため）。次に、チケットの担当者が roster にいなければ、Slack MCP でメールアドレスから探して `member-add.md` の手順で登録する。見つからない人は出力で知らせ、`owner` はそのメールアドレスのローカル部にしておく。roster の各人の `avatar` が空なら取り直す。
5. **チケットを組み立てる**: 各チケットに `type` / `steps` / `stepAt` / `progress` / `dependsOn` / `status` を入れる（`step-templates.md`、`facts.md`）。PR があれば `prs`（PR ごとの `reviewers` を含む）も入れ、実装の型は PR の状態で `stepAt` を決める（`step-templates.md` の「PR の事実で決まる工程」）。`ball` は議事録で明確に依頼されたときだけ入れる。Jira のチケットの記述に依存の中身が書いてあれば `waiting` / `depNotes` も入れる（`facts.md` の「依存作業待ち」）。`dropped` は `progress: null`。オープンな PR どうしの衝突も確かめる。
6. **議事録から足す**: Notion URL があれば読み、Jira のリンクにない依存（「A が終わらないと B に入れない」など）を `dependsOn` に足す。プランニングで議論したこと（スプリントゴール、担当の割り振り、Devin に任せるものなど）を `decisions`（`source: planning`、`ref` は議事録）に入れる。議論中のことと `persist` は `daily.md` の2aと3の基準で扱う。
7. **スプリントの枠を書く**: `sprint/current` を `set` で書く。`state: active`、`days`（`start` から `end` まで、土日を除く日付）、`members`（担当者と議事録に出た人。Slack 名の五十音順でよい）、`lastDailyAt: null`。
8. **書く**: チケット、`decisions`、`log`（`cmd: "open"`）を、50 op ずつに分けて送る。送るたびに2秒あける。
9. **出力する**: 「更新しました」の形で、取り込んだ件数（チケット・メンバー・アイコン取得数・依存の数）を表にする。続けて次を伝える。
   - 新しくボードを作った場合: ボードを開いてチームに**共有（編集できる権限）**し、URL をメンバーに伝えること。各メンバーは `/sprint-sync install <Jiraキー> <URL>` を実行すること。
   - roster に登録できなかった人。
   - 依存を議事録から推測で足したものがあれば、そのチケット。
