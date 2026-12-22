# `/sprint-sync install <Jiraキー> <ボードURL>`: 使えるようにする

各メンバーが最初に1回実行する。リポジトリが複数あれば、リポジトリ（とワークツリー）ごとにも実行する。

このスキルは、プロダクトのリポジトリの `.claude/skills/sprint-sync` に置いたコピーから読み込まれる（人が Telepathia のチェックアウトから `cp -R` で置く。`docs/02-setup.md`）。シンボリックリンクだと、`open`・`rebuild` の `publish_files` がリンク先のファイルを拒否してボードを作れない。`.claude/skills/sprint-sync` がリンクなら、コピーで置き直すよう人に伝える。そのため、他のディレクトリで起動した Claude Code にはスキルが見えない。

## 手順

1. **ボードに届くか確かめる**: `get_artifact` に URL を渡して `slug` を引き、`db_get` で `sprint/current` を読む。読めなければ、ボードがまだ共有されていない可能性を伝えて止める。
2. **移転を確かめる**: `settings/team` を `db_get` で読む。`movedTo` があれば、渡された URL は古いボード。`movedTo` の URL と `slug` に切り替えて続け、出力でそのことを伝える。
3. **チームの設定を確かめる**: `settings/team` の `jira.site` と `github.owner` が空なら、`facts.md` の「チームの設定」の方法で決めて書く（`log` も残す）。
4. **リポジトリにルールとボードを入れる**: いまのリポジトリのルート（`git rev-parse --show-toplevel`）の `CLAUDE.local.md` に、次の2つがなければ足す。ファイルがなければ作る。

   ```markdown
   @.claude/skills/sprint-sync/rules.md

   ## Telepathia ボード

   - PAY: https://claude.ai/artifact/…（slug: 00000000-0000-0000-0000-000000000000）
   ```

   - ルールの行は1つだけ。
   - 「## Telepathia ボード」の節には、Jira キーごとに1行。同じキーの行があれば、URL と slug を書き換える。
5. **git に載らないようにする**: `git check-ignore -q CLAUDE.local.md` と `git check-ignore -q .claude/skills/sprint-sync` で、どちらも無視されているか確かめる。されていなければ、`git rev-parse --git-path info/exclude` のファイルに `/CLAUDE.local.md` と `/.claude/skills/sprint-sync` を足す（チームの `.gitignore` は変えない）。
6. **自分を登録する**: `git config user.email` が roster の `githubEmail` になければ、続けて `member-add.md` の手順を実行する。
7. 出力する: 設定したボード、`CLAUDE.local.md` に足したもの、除外の設定、roster の登録状況。次のセッションからルールが読み込まれることを伝える。

## モノレポや、ボードを使わないプロジェクトと同居するとき

コピーしたスキルも `CLAUDE.local.md` も各自のローカルにだけあるので、ボードを使わない人の Claude には影響しない。ルールは `CLAUDE.local.md` の「## Telepathia ボード」に載っている Jira キーのチケットを扱うときだけ働くので、同じリポジトリでボードを使わないプロジェクトの作業をしても、ボードには書き込まない。
