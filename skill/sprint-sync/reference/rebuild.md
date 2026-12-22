# `/sprint-sync rebuild <Jiraキー> [PJ名]`: ボードを作り直す

ボードのページやデータが壊れたとき（表示されない、データが不整合で直せない、誤って消した）に、SM かチーフが実行する。ボードの URL が変わるので、最終手段として使う。

## 手順

1. 何が壊れているのかを人に確かめ、作り直すことの了解を取る。URL が変わること、新しいボードをチームに共有し直す必要があることを伝える。
2. 古いボードから `roster` と `settings/team` を全件読む（読めなければ空から始める）。
3. 新しいボードを作る: `publish_files` で `${CLAUDE_SKILL_DIR}/board/index.html` を `index.html` として公開（タイトルは `SKILL.md` の「ボードのタイトル」）→ `declare_capabilities` で `{ "db": {} }`。
4. `roster` と `settings/team` を新しいボードに書き写す。`settings/team` の `movedTo` は写さない。
5. 自分の `CLAUDE.local.md` の「## Telepathia ボード」の `<Jiraキー>` の行を、新しい `url` と `slug` に書き換える。
6. **移転先を古いボードに残す**: 古いボードの `settings/team` に `movedTo`（新しい `url`・`slug`、`at`）を `merge` で書き、`log` も残す。各メンバーの AI は、次に古いボードを読んだときにこれを見て、自分の `CLAUDE.local.md` を書き換える（`SKILL.md` の「最初に必ずすること」の3）。古いボードに書けなければ、出力でそのことを伝える。
7. スプリントの途中なら、続けて `open.md` の手順3以降を実行して Jira から取り込み直す。前のボードの `decisions` / `risks` / `proposals` が読めれば書き写す。
8. 出力する: 新しい URL、書き写した件数、新しいボードをチームに**編集できる権限で共有**する必要があること。6で移転先を残せたなら、メンバーは何もしなくてよい（共有されていれば、各自の AI が次のセッションで切り替える）。残せなかったなら、各メンバーが `/sprint-sync install <Jiraキー> <新しいURL>` を実行する必要がある。古いボードは、全員が切り替わるまで消さない。
