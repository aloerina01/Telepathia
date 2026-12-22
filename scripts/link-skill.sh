#!/usr/bin/env bash
# sprint-sync スキルを、プロダクトのリポジトリ（またはワークツリー）にだけ見えるようにする。
#
# 使い方: scripts/link-skill.sh <プロダクトのリポジトリのパス>
#
# - <リポジトリ>/.claude/skills/sprint-sync に、このチェックアウトの skill/sprint-sync へのリンクを張る
# - リンクと CLAUDE.local.md を .git/info/exclude に足し、チームのリポジトリに載らないようにする
#
# この後、そのリポジトリで Claude Code を起動し、/sprint-sync install <Jiraキー> <ボードURL> を実行する。
set -euo pipefail

target="${1:?プロダクトのリポジトリのパスを渡してください}"
src="$(cd "$(dirname "$0")/../skill/sprint-sync" && pwd)"
repo="$(git -C "$target" rev-parse --show-toplevel)"
dest="$repo/.claude/skills/sprint-sync"

mkdir -p "$repo/.claude/skills"
if [ -L "$dest" ] || [ -e "$dest" ]; then
  echo "すでにあります: $dest"
else
  ln -s "$src" "$dest"
  echo "リンクしました: $dest -> $src"
fi

exclude="$(git -C "$repo" rev-parse --path-format=absolute --git-path info/exclude)"
mkdir -p "$(dirname "$exclude")"
touch "$exclude"
for pattern in /.claude/skills/sprint-sync /CLAUDE.local.md; do
  if grep -qxF "$pattern" "$exclude"; then
    echo "除外済み: $pattern"
  else
    echo "$pattern" >> "$exclude"
    echo "除外に足しました: $pattern"
  fi
done

echo
echo "次に、$repo で Claude Code を起動し、/sprint-sync install <Jiraキー> <ボードURL> を実行してください。"
