# `/sprint-sync update`: 自分の範囲を更新する

自分の人の担当チケット（と、レビューしたチケットの `prs` / `ball`）を、事実に合わせて更新する。

## 手順

1. **対象を決める**: 会話で扱っているチケット。指定がなければ、自分の担当チケットのうち `done` 以外の全件。
2. **読む**: 対象チケット、`risks`、`proposals`、`sprint/current` を読み、それぞれの version を控える。
3. **事実を集める**（`facts.md`）: Jira の状態、紐づく PR とレビュー、このセッションで行った作業（ブランチ、コミット、テストの結果、会話の内容）。
4. **差分を作る**: 次の項目を上から順に確かめ、変わったものだけを差分にする。
   - `status`（`data-model.md` の表に従う。`waiting` は「`dependsOn` に未完了があって進めない」ときに付け、解けたら外す。`pending` は付けない）
   - `type` と `steps`（未設定なら `step-templates.md` で選ぶ）、`stepAt`
   - `progress` と `progressEstimated`
   - `startedAt`（初めて `doing` になったときだけ入れる。`review` に移っても消さない。以後は変えない）
   - `prs`（PR ごとの `reviewers` を含む。`facts.md`）、`ball`
   - `dependsOn`（作業中に新しく分かった依存を足す）
   - 議論したこと（下の「作業中に分かった事実」）
5. **チームへの影響を確かめる**:
   - 自分の PR と、他のオープン PR とで衝突がないか（`facts.md`）。あれば `risks` に追加（L1）。
   - `open` の `risks` の `resolveWhen` が満たされていないか。満たされていれば `resolved` にし、`resolvedNote` に何で解けたかを書く。
   - 依存先・依存元の状態が変わったことで、自分の `waiting` が付く／外れるか。
   - L2 / L3 の条件（`write-rules.md`）に当てはまる状況か。L3 なら `proposals` に追加する。
6. **書く**: 差分と `log` を1回の `db_write` にまとめる。チケットの `updatedAt` / `updatedBy`、`sprint/current` の `updatedAt` / `updatedBy` も入れる。`ifVersion` で拒否されたら 2 から やり直す。
7. **出力する**（`output-format.md`）。L2 があれば最後に添える。

## 他の人の PR をレビューしたとき

レビューを提出した後に実行する。相手のチケットには `prs` と `ball` だけを書く。

- レビューした PR の `reviewers` を、`facts.md` の手順で取り直す（自分の人の最新のレビューが `approved` / `changes` / `commented` で入る）。チケット直下の `reviewers` には書かない。
- 修正依頼なら `ball` を担当者に戻す（担当者と同じなら `ball` を消す）。承認で、他に待っているレビューがなければ `ball` を消す。
- 進捗・工程・状態は書かない。担当者の AI が次の `update` で反映する。
- 相手のチケットに問題を見つけたら `risks` に記録する。

## 作業中に分かった事実

コードを調べるなど、作業の中で残す価値のある事実（仕様・制約・経緯など）が分かったら、`decisions`（議論したこと）に1件足す。

- `source: "work"`、`date` は今日、`tickets` はそのチケット。
- `ref` はチケットか PR（`{ "label": "PAY-202", "url": <チケットの URL> }` や `{ "label": "org/app#812", "url": <PR の URL> }`）。
- `persist` は `daily.md` の3と同じ基準で付ける（AI が今後まちがえないために要るか）。
- 出力の項目名は「議論したこと」。

## デイリー前の更新

デイリーの前に1回、自分の担当チケット全件を対象にこの手順を実行する。変化がなくても「ボードの更新はありません（デイリー前の確認）」と出す。
