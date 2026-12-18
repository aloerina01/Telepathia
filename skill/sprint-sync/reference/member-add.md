# `/sprint-sync member add [Slack名]`: roster に登録する

Slack名を省くと自分の人を、指定するとその人を登録する（SM がまとめて登録するときなど）。既にいれば、空の項目だけを埋め直す。ただし AI が推測した `githubLogin`（`githubLoginSource: "inferred"`）は空とみなして登録し直す。

## 手順

1. **Slack**: Slack MCP でユーザーを探す（自分なら `git config user.email` のアドレスで、指定があれば名前で）。`slackName`（表示名。roster の id になる）と `slackId` を得る。
2. **GitHub**: 自分なら `git config user.email` → `githubEmail`、`gh api user --jq .login` → `githubLogin`。他の人なら人に聞く。ここで登録した `githubLogin` は、AI の推測（`facts.md`）より常に優先する。推測の値があれば上書きし、`githubLoginSource` を消す（または `"registered"` にする）。
3. **Jira**: 自分なら Atlassian MCP の `atlassianUserInfo` のメール → `jiraEmail`。分からなければ Slack のメールアドレスを使う。
4. **アイコン**: Slack のプロフィールの `image_72` を取得し、data URI にする。

   ```bash
   curl -sfL "<image_72 の URL>" -o /tmp/sprint-sync-avatar
   file -b --mime-type /tmp/sprint-sync-avatar   # image/png か image/jpeg であること
   base64 < /tmp/sprint-sync-avatar | tr -d '\n'
   ```

   20KB を超える、取れない、画像でない、のどれかなら `avatar: null`（ボードでは頭文字で表示）。
5. `roster/<slackName>` に書く（既存なら `merge`）。`log` にも残す。
6. 出力する（`output-format.md`）。決められなかった項目があれば、その項目と埋め方を伝える。
