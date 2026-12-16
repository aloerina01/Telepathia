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

## 1. スキルを入れる（全員）

`skill/sprint-sync` フォルダを、ユーザー単位のスキルの場所にコピーします。

```bash
cp -R ai-scrum/skill/sprint-sync ~/.claude/skills/sprint-sync
```

チームでスキルを更新していくなら、コピーの代わりにシンボリックリンクを張ると、`git pull` で更新が届きます。

```bash
ln -s "$(pwd)/ai-scrum/skill/sprint-sync" ~/.claude/skills/sprint-sync
```

`config.json` は各自の手元にだけ作られます（リンクの場合はリポジトリ内にできるので、`.gitignore` に `ai-scrum/skill/sprint-sync/config.json` を足してください）。

## 2. ボードを作る（SM またはチーフ、最初の1回）

スプリントプランニングの後に、Claude Code で実行します。

```
/sprint-sync open PAY https://www.notion.so/…（プランニングの議事録。省略可）
```

ボードがまだなければ、このときに作られます。できたら次を行います。

1. 出力された URL をブラウザで開く。
2. ボードを**チームに共有し、編集できる権限を付ける**（claude.ai の共有メニューから）。AI はこの権限でデータを書き込みます。
3. URL をチームに伝える。

## 3. 使えるようにする（全員、リポジトリごと）

ボードの URL を受け取ったら、作業するリポジトリで実行します。

```
/sprint-sync install PAY https://claude.ai/artifact/…
```

次のことが行われます。

- `~/.claude/skills/sprint-sync/config.json` にボードを登録する
- リポジトリの `CLAUDE.local.md` に `@~/.claude/skills/sprint-sync/rules.md` の1行を足す（なければ作る）
- `CLAUDE.local.md` が git に載らないよう、`.git/info/exclude` に足す
- 自分がまだ roster にいなければ、Slack・GitHub・Jira の情報とアイコンを登録する

`CLAUDE.local.md` は各自の手元にだけあるので、ボードを使っていない人の Claude には影響しません。リポジトリやワークツリーを増やしたら、そこでも `install` を実行してください。

## 4. 動いているか確かめる

チケット番号を含むブランチで新しいセッションを開くか、最初のメッセージでチケット番号に触れると、AI がコマンドなしでボードを読んで「ボードを読みました」と要約を出します。最初に pstack や grilling などの別のスキルを呼んだときも、先にボードを読みます。出なければ `/sprint-sync` を実行して、エラーの内容を確かめてください。

## 困ったとき

| 症状 | 対処 |
|---|---|
| 「install を先に実行してください」と出る | `/sprint-sync install <キー> <URL>` |
| 「roster にいません」と出る | `/sprint-sync member add` |
| ボードに書き込めない | オーナーに、ボードを編集できる権限で共有してもらう |
| アイコンが頭文字のまま | `/sprint-sync member add` を再実行（Slack から取り直す） |
| ボードが壊れた | オーナーが `/sprint-sync rebuild <キー>`。URL が変わるので、全員 `install` をやり直す |
