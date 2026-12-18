# Telepathia — AIを透明性の内側に入れるスクラム（試行キット）

スクラムの透明性の範囲に、各エンジニアの AI（Claude Code）を入れるための運用ドキュメントとスキルです。スプリント中の揮発情報（依存・衝突・障壁・工程・進捗・受け渡し・議論したこと）を、人と AI が同じボードで読み書きします。

## 中身

| パス | 内容 | 読む人 |
|---|---|---|
| [docs/01-guide.md](docs/01-guide.md) | 運用ガイド（考え方、役割、スプリントの流れ、AI が書く範囲と提案のレベル） | チーム全員 |
| [docs/02-setup.md](docs/02-setup.md) | 導入手順 | チーム全員 |
| [docs/03-board.md](docs/03-board.md) | ボードの見方 | チーム全員 |
| [docs/04-checklists.md](docs/04-checklists.md) | 昇格チェックリストと評価シート | SM・チーム全員 |
| [docs/05-future.md](docs/05-future.md) | v2 の候補、Devin の加え方 | 試行後に |
| [skill/sprint-sync/](skill/sprint-sync/) | `/sprint-sync` スキル本体（AI が読む） | AI・スキルを直す人 |
| [skill/sprint-sync/board/index.html](skill/sprint-sync/board/index.html) | ボードのページ（`open` / `rebuild` で公開される） | スキルを直す人 |
| [skill/sprint-sync/reference/data-model.md](skill/sprint-sync/reference/data-model.md) | ボードのデータ設計 | スキルを直す人 |

## はじめかた

1. 全員: `cp -R ai-scrum/skill/sprint-sync ~/.claude/skills/`
2. SM: プランニングの後に `/sprint-sync open <Jiraキー>`。できたボードをチームに編集権限で共有する
3. 全員: 作業するリポジトリで `/sprint-sync install <Jiraキー> <ボードURL>`

詳しくは [docs/02-setup.md](docs/02-setup.md)。

## 試行前に確かめること

設計時に机上でしか確かめていない前提です。最初の動作確認で、上から順に確かめてください。

| # | 前提 | 確かめ方 | だめだったときの代わり |
|---|---|---|---|
| 1 | ボードのオーナー以外のメンバーも、共有されたボードの `db` に MCP で書き込める | オーナー以外が `/sprint-sync member add` を実行する | 書き込みをオーナーの AI に集める運用に変える |
| 2 | `CLAUDE.local.md` の `@~/.claude/skills/sprint-sync/rules.md` が読み込まれる | `install` 後の新しいセッションで `/memory` を開く | `CLAUDE.local.md` にルールの本文を直接書く |
| 3 | スキル本文の `${CLAUDE_SKILL_DIR}` が展開される | `/sprint-sync` 実行時に config を読めるか | `~/.claude/skills/sprint-sync/` の絶対パスに置き換える |
| 4 | Jira のスプリントのフィールド（開始日・終了日・ゴール）を見つけられる | `open` の出力で期間とゴールが正しいか | `config.json` にフィールド ID を書いて固定する |
| 5 | `gh search prs` でチケットのキーから PR を引ける | PR のあるチケットで `update` | リポジトリを `config.json` に列挙し `gh pr list --search` を使う |
| 6 | Slack のアイコンを取得して data URI にできる | `member add` の後にボードでアイコンが出るか | 頭文字表示のまま運用する |
| 7 | ボードが実データで崩れずに表示される（チケット20件超、2週間スプリント、ゴールなし） | `open` 後にボードを開く | 表示の不具合として `board/index.html` を直す |
| 8 | 別のスキル（pstack、grilling）から始めたセッションでも、コマンドなしで最初にボードを読む | チケット番号を含むブランチで `/grilling …` から始める | `SessionStart` フックで「先にボードを読む」指示を差し込む |

## まだないもの

- 架空チームの1週間分のサンプル（プランニング → デイリー×4 → レビュー・レトロ → クローズの、ボードの変化と AI の出力例）。動作確認の後に、実際の出力に合わせて作ります。
- 静的な見本: 「Telepathia（スプリント揮発ボード） 全体サンプル」（Claude Artifact）で、ボードの完成形と、更新履歴・ヘッダーの状態ごとの見え方を確認できます。
