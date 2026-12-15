#!/bin/sh
# Exercise the real Git subtree commands with a disposable upstream.
set -eu

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
source_repo="$work/theme source"
bundle="$work/bundle"
prefix=submonokai-nvim
script=scripts/sync-submonokai-nvim.sh

for repo in "$source_repo" "$bundle"; do
  git init -q -b master "$repo"
  git -C "$repo" config user.name 'Subtree test'
  git -C "$repo" config user.email 'test@example.invalid'
done

mkdir "$bundle/scripts"
cp "$script" "$bundle/scripts/"
echo old > "$source_repo/old"
git -C "$source_repo" add old
git -C "$source_repo" commit -qm 'Initial theme'
cd "$bundle"
git add "$script"
git commit -qm 'Add sync script'
git subtree add --prefix="$prefix" --squash "$source_repo" master

git -C "$source_repo" mv old new
git -C "$source_repo" commit -qm 'Rename theme file'
before=$(git rev-parse HEAD)
echo keep > local
if sh "$script" "$source_repo"; then
  echo 'Sync accepted a dirty checkout' >&2
  exit 1
fi
test "$(cat local)" = keep
test "$(git rev-parse HEAD)" = "$before"
mv local "$work/"

sh "$script" "$source_repo"
test "$(git rev-parse "HEAD:$prefix")" = "$(git -C "$source_repo" rev-parse 'HEAD^{tree}')"
after=$(git rev-parse HEAD)
sh "$script" "$source_repo"
test "$(git rev-parse HEAD)" = "$after"

echo keep > "$prefix/local"
git add "$prefix/local"
git commit -qm 'Simulate a local theme change'
if sh "$script" "$source_repo"; then
  echo 'Sync accepted a divergent subtree' >&2
  exit 1
fi
test "$(cat "$prefix/local")" = keep
