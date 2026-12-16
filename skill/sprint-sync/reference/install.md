# `/sprint-sync install <Jiraキー> <ボードURL>`: 使えるようにする

各メンバーが最初に1回実行する。リポジトリが複数あれば、リポジトリ（とワークツリー）ごとにも実行する。

## 手順

1. **config**: `${CLAUDE_SKILL_DIR}/config.json` がなければ `config.example.json` を写して作る。`boards.<Jiraキー>` に `url` と `slug` を書く。`slug` は `get_artifact` に URL を渡して引く。`jiraSite` と `githubOwner` が例のままなら、人に聞いて埋める。
2. **ボードに届くか確かめる**: `db_get` で `sprint/current` を読む。読めなければ、ボードがまだ共有されていない可能性を伝えて止める。
3. **リポジトリにルールを入れる**: いまのリポジトリのルート（`git rev-parse --show-toplevel`）の `CLAUDE.local.md` に、次の1行がなければ足す。ファイルがなければ作る。

   ```
   @~/.claude/skills/sprint-sync/rules.md
   ```

4. **git に載らないようにする**: `git check-ignore -q CLAUDE.local.md` で無視されているか確かめる。されていなければ、`.git/info/exclude` に `CLAUDE.local.md` を足す（チームの `.gitignore` は変えない）。
5. **自分を登録する**: `git config user.email` が roster の `githubEmail` になければ、続けて `member-add.md` の手順を実行する。
6. 出力する: 設定したボード、`CLAUDE.local.md` に足したかどうか、除外の設定、roster の登録状況。次のセッションからルールが読み込まれることを伝える。

## モノレポや、ボードを使わないプロジェクトと同居するとき

ルールは `CLAUDE.local.md`（各自のローカルにだけある）から読み込むので、ボードを使わない人の Claude には影響しない。ルールは `config.json` に載っている Jira キーのチケットを扱うときだけ働くので、同じリポジトリでボードを使わないプロジェクトの作業をしても、ボードには書き込まない。
