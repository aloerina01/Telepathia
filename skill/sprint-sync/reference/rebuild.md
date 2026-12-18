# `/sprint-sync rebuild <Jiraキー>`: ボードを作り直す

ボードのページやデータが壊れたとき（表示されない、データが不整合で直せない、誤って消した）に、SM かチーフが実行する。ボードの URL が変わるので、最終手段として使う。

## 手順

1. 何が壊れているのかを人に確かめ、作り直すことの了解を取る。URL が変わり、全員が `install` をやり直す必要があることを伝える。
2. 古いボードから `roster` と `settings/team` を全件読む（読めなければ空から始める）。
3. 新しいボードを作る: `publish_files` で `${CLAUDE_SKILL_DIR}/board/index.html` を公開 → `declare_capabilities` で `{ "db": {} }`。
4. `roster` と `settings/team` を新しいボードに書き写す。
5. `config.json` の `boards.<Jiraキー>` を新しい `slug` と `url` に書き換える。
6. スプリントの途中なら、続けて `open.md` の手順3以降を実行して Jira から取り込み直す。前のボードの `decisions` / `risks` / `proposals` が読めれば書き写す。
7. 出力する: 新しい URL、書き写した件数、チームへの共有と各メンバーの `/sprint-sync install <Jiraキー> <新しいURL>` が必要なこと。古いボードは人が削除してよい。
