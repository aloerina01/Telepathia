# 導入手順

## 前提

全員の Claude Code で、次の MCP と CLI が使えること。

| 用途 | 必要なもの |
|---|---|
| ボードの読み書き | `claude-artifacts` MCP（claude.ai にサインインした Claude Code なら使える） |
| チケット・スプリント | Atlassian（Jira）MCP |
| デイリーの文字起こし | Notion MCP（ファシリテーターだけ） |
| アイコン・メンバー情報 | Slack MCP |
| PR とレビュー | `gh` CLI（ログイン済み） |

Jira のスプリントにはゴールと期間（開始日・終了日）を設定しておきます。ゴールがなくても動きますが、ボードのヘッダーに「未設定」と出ます。

## 1. スキルを入れる（全員、リポジトリごと）

Telepathia のリポジトリを手元にクローンし、そのディレクトリで、作業するプロダクトのリポジトリごとに、スキルへのシンボリックリンクを置きます。

```bash
mkdir -p ~/src/your-product/.claude/skills
ln -s "$PWD/skill/sprint-sync" ~/src/your-product/.claude/skills/sprint-sync
```

リンク元は絶対パスにしてください（`$PWD` を付けているのはそのためです）。

スキルはそのリポジトリで起動した Claude Code にだけ見えます。プライベートな相談など、他のディレクトリでの作業では使われません。

スキルのリンクは、次の `install` で `.git/info/exclude` に足されるので、チームのリポジトリには載りません（`install` を実行するまでは、`git status` に未追跡として出ます）。

スキルを更新するときは、Telepathia のリポジトリで `git pull` するだけです。リンクしているすべてのリポジトリとワークツリーに反映されます。

## 2. ボードを作る（SM またはチーフ、最初の1回）

スプリントプランニングの後に、Claude Code で実行します。

```
/sprint-sync open PAY 経費精算 https://www.notion.so/…（PJ名と議事録は省略可）
```

ボードがまだなければ、このときに作られます。ボードのタイトルは「Telepathia｜<PJ名>」になります（PJ名を省くと Jira キー）。Jira のサイトと GitHub の org もボードに記録されるので、メンバーが個別に設定する必要はありません。できたら次を行います。

1. 出力された URL をブラウザで開く。
2. ボードを**チームに共有し、編集できる権限を付ける**（claude.ai の共有メニューから）。AI はこの権限でデータを書き込みます。
3. URL をチームに伝える。

## 3. 使えるようにする（全員、リポジトリごと）

ボードの URL を受け取ったら、作業するリポジトリで実行します。

```
/sprint-sync install PAY https://claude.ai/artifact/…
```

次のことが行われます。

- リポジトリの `CLAUDE.local.md` に、ルールを読み込む `@.claude/skills/sprint-sync/rules.md` の行と、「## Telepathia ボード」の節（Jira キーとボードの URL）を足す（なければ作る）
- `CLAUDE.local.md` とスキルのリンクを `.git/info/exclude` に足し、git に載らないようにする
- 自分がまだ roster にいなければ、Slack・GitHub・Jira の情報とアイコンを登録する

`install` の後、そのリポジトリで最初に Claude Code を起動すると「Allow external CLAUDE.md file imports?」と聞かれます。**許可してください**。断るとルールが読み込まれず、AI がチケットに応じてボードを読んだり更新したりしなくなります。この確認が出るのは、ルールのファイルがスキルのリンクの先、つまりプロジェクトの外にある Telepathia のクローンにあるためで、プロジェクト（ワークツリー）ごとに1回出ます。

`CLAUDE.local.md` は各自の手元にだけあるので、ボードを使っていない人の Claude には影響しません。リポジトリやワークツリーを増やしたら、そこでもスキルのリンクと `install` を実行してください。

## 4. 動いているか確かめる

チケット番号を含むブランチで新しいセッションを開くか、最初のメッセージでチケット番号に触れると、AI がコマンドなしでボードを読んで「ボードを読みました」と要約を出します。最初に pstack や grilling などの別のスキルを呼んだときも、先にボードを読みます。出なければ `/sprint-sync` を実行して、エラーの内容を確かめてください。

## 困ったとき

| 症状 | 対処 |
|---|---|
| 「install を先に実行してください」と出る | `/sprint-sync install <キー> <URL>` |
| 「roster にいません」と出る | `/sprint-sync member add` |
| ボードに書き込めない | オーナーに、ボードを編集できる権限で共有してもらう |
| アイコンが頭文字のまま | `/sprint-sync member add` を再実行（Slack から取り直す） |
| チケットの作業を始めても、AI がボードを読まない | 起動時の「Allow external CLAUDE.md file imports?」を断った可能性がある。Claude Code の `/memory` で `rules.md` が読み込まれているか確かめ、読み込まれていなければ、Claude Code を起動し直して確認に許可で答える |
| `/sprint-sync` が見つからない | そのリポジトリの `.claude/skills/sprint-sync` にスキルのリンクを置いたか確かめる。ワークツリーごとに必要。`ls -L` でリンク先が見えなければ、Telepathia を移動したか、リンク元が相対パスになっている |
| ボードが壊れた | オーナーが `/sprint-sync rebuild <キー> [PJ名]` を実行し、新しいボードを編集できる権限で共有する。古いボードに移転先が残るので、各メンバーの AI が次のセッションで自動で切り替える |
