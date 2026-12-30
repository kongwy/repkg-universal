#!/bin/bash
# Merges upstream's master, or the given upstream commit, into the current checkout. Never pushes.
# Stops with an error on a conflict and leaves the checkout as it was.
set -euo pipefail
cd "$(dirname "$0")/.."

upstream=https://github.com/notscuffed/repkg.git
summary=${GITHUB_STEP_SUMMARY:-/dev/stdout}
output=${GITHUB_OUTPUT:-/dev/null}

git fetch --no-tags "$upstream" master
sha=$(git rev-parse --verify "${1:-FETCH_HEAD}^{commit}")

if git merge-base --is-ancestor "$sha" HEAD; then
    echo "Already up to date with upstream (${sha:0:7})." >> "$summary"
    exit 0
fi

# Only fills in a name where none is configured, as on a GitHub runner.
if ! git config user.email > /dev/null; then
    export GIT_AUTHOR_NAME='github-actions[bot]' GIT_COMMITTER_NAME='github-actions[bot]'
    export GIT_AUTHOR_EMAIL='41898282+github-actions[bot]@users.noreply.github.com'
    export GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
fi

new=$(git log --oneline "HEAD..$sha")

if ! git merge --no-edit -m "Merge upstream ${sha:0:7}" "$sha"; then
    {
        echo "Upstream ${sha:0:7} conflicts with this fork. Nothing was changed. Files in conflict:"
        echo
        git diff --name-only --diff-filter=U | sed 's/^/- /'
    } >> "$summary"
    git merge --abort || true
    echo "::error::Upstream ${sha:0:7} needs a manual merge, see packaging/README.md"
    exit 1
fi

echo "sha=$sha" >> "$output"
{
    echo "Merged upstream ${sha:0:7}. New commits:"
    echo
    echo '```'
    echo "$new"
    echo '```'
} >> "$summary"
