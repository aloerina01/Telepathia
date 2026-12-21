---
name: sprint-sync
description: Telepathia（スプリント揮発ボード。チーム共有の Claude Artifact）を読み書きする。設定済みの Jira プロジェクトのチケットで作業を始めるとき、チケットの状態が変わったとき（着手・PR作成・マージ・レビュー・依存待ち・新しい依存や衝突の発見・受け渡し予定の変更）、セッションを終えるとき、議事録や Slack の URL を取り込むとき、デイリーやスプリントの開始・終了のときに使う。
argument-hint: "[<URL …> | update | daily <Notion URL> | open <Jiraキー> | close | rebuild <Jiraキー> | install <Jiraキー> <ボードURL> | member add [Slack名]]"
---

# sprint-sync

チームがスプリント中に話したこと・決めたこと・まだ議論中のことのうち、人の頭の中とログにしかない情報を、人とメンバー全員の AI が同じボードで共有するためのスキル。正式なチケット状態は Jira に置く。恒久的に残すべき情報はボードで候補として示し、スプリントの終わりに恒久的な場所へ移す。

## 最初に必ずすること

1. `${CLAUDE_SKILL_DIR}/config.json` を読む。`boards` に Jira キーごとのボード（`slug` と `url`）がある。ファイルがない、または対象のキーがなければ、`install` か `open` 以外は止めて「`/sprint-sync install <Jiraキー> <ボードURL>` を先に実行してください」と伝える。
2. 自分の人を特定する。`git config user.email` を `roster` の `githubEmail` と照らす（`db_query` で `roster` を `githubEmail` で検索）。見つからなければ `/sprint-sync member add` を案内し、`install` / `member add` / `open` 以外は止める。`open` のときは、`open` の中で先に自分を登録する（`reference/open.md`）。
3. 対象のボードを決める。引数に Jira キーがあればそれ、なければいま扱っているチケットのキー（ブランチ名、PR、会話中のチケット番号）のプロジェクト部分で `boards` を引く。

## サブコマンド

引数の最初の語で分ける。最初の語が URL なら引数なしと同じ扱いで、URL を取り込む。手順はそれぞれのファイルにある。読んでから実行する。

| 引数 | いつ | 手順 |
|---|---|---|
| （なし） | セッション開始。Jira のスプリントと PR の最新状態を取り込み、差分だけを書いて（`db_write` 1回＋`log` 1件）、自分に関係する部分を要約する | [reference/read.md](reference/read.md) |
| `<URL …>` | 引数なしと同じことに加えて、URL の中身を取り込む。Notion のページ（議事録など）・Slack のスレッド・Slack のチャンネル（直近24時間） | [reference/read.md](reference/read.md)、[reference/daily.md](reference/daily.md) |
| `update` | 状態が変わったとき・デイリー前・セッション終了時 | [reference/update.md](reference/update.md) |
| `daily <Notion URL>` | デイリーの後。渡した URL を朝会議事録として取り込み、「直前のデイリー」の時刻を更新する。ファシリテーターが1回だけ実行 | [reference/daily.md](reference/daily.md) |
| `open <Jiraキー> [Notion URL …]` | スプリント開始時。SM かチーフが実行 | [reference/open.md](reference/open.md) |
| `close` | スプリント終了時。データを消し、済んでいない昇格チェックリストを出力する | [reference/close.md](reference/close.md) |
| `rebuild <Jiraキー>` | ボードが壊れたときに作り直す | [reference/rebuild.md](reference/rebuild.md) |
| `install <Jiraキー> <ボードURL>` | 各メンバーが最初に1回。リポジトリごとにも1回 | [reference/install.md](reference/install.md) |
| `member add [Slack名]` | 自分（または他の人）を roster に登録 | [reference/member-add.md](reference/member-add.md) |

## どのコマンドでも参照するもの

- データの形と書き込みの約束: [reference/data-model.md](reference/data-model.md)
- 書いてよい範囲と提案のレベル（L0〜L3）: [reference/write-rules.md](reference/write-rules.md)
- Jira と GitHub から事実を集める方法: [reference/facts.md](reference/facts.md)
- 工程の型: [reference/step-templates.md](reference/step-templates.md)
- 書き込んだ後の「更新しました」の出力: [reference/output-format.md](reference/output-format.md)

## 使うツール

- ボード: `claude-artifacts` MCP の `db_get` / `db_list` / `db_query` / `db_write`、作成時は `publish_files` と `declare_capabilities`
- Jira: Atlassian MCP（`searchJiraIssuesUsingJql` など）
- 議事録・Notion ページ: Notion MCP
- アイコンとメンバー情報、Slack のスレッドとチャンネル: Slack MCP
- PR とレビュー: `gh` CLI

どれかが使えないときは、その部分を飛ばしたことを出力の理由行に書いて先に進む。推測で埋めない。
