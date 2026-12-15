#!/bin/sh
# Update the Neovim subtree locally. Only the GitHub workflow pushes changes.
set -eu

if [ "$#" -gt 2 ]; then
  printf 'Usage: %s [repository [ref]]\n' "$0" >&2
  exit 1
fi

cd "$(dirname "$0")/.."
prefix=submonokai-nvim
repository=${1:-https://github.com/scruffydan/submonokai-nvim.git}
ref=${2:-master}

changes=$(git status --porcelain --untracked-files=normal)
if [ -n "$changes" ]; then
  echo 'Commit or move aside local changes before syncing submonokai-nvim.' >&2
  exit 1
fi

git check-ref-format "refs/heads/$ref"
git fetch --no-tags -- "$repository" "$ref"
# The squash merge can fetch a previous split and overwrite FETCH_HEAD.
revision=$(git rev-parse --verify 'FETCH_HEAD^{commit}')
git subtree merge --prefix="$prefix" --squash -- "$revision" "$repository"

upstream=$(git rev-parse --verify "$revision^{tree}")
bundled=$(git rev-parse --verify "HEAD:$prefix")
if [ "$bundled" != "$upstream" ]; then
  echo 'submonokai-nvim differs from the fetched tree. Inspect local commits before pushing.' >&2
  exit 1
fi
