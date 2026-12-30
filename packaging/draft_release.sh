#!/bin/bash
# Creates a draft GitHub release from the packed files in a folder. Used by the Release workflow.
# A draft that was never published is replaced, so there is only ever one.
# The tag is upstream's version plus a revision of this fork: v0.4.0-r1, v0.4.0-r2, ...
set -euo pipefail

files=$(cd "$1" && pwd)
cd "$(dirname "$0")/.."

for name in RePKG-macos-arm64.zip RePKG-macos-x64.zip RePKG-linux-x64.tar.gz; do
    test -s "$files/$name" || { echo "Missing: $name"; exit 1; }
done

version=$(sed -n 's/.*<Version>\(.*\)<\/Version>.*/\1/p' RePKG/RePKG.csproj | head -1)
releases=$(gh api --paginate "repos/$GITHUB_REPOSITORY/releases" --jq '.[] | "\(.draft) \(.id) \(.tag_name)"')
taken=$(awk '$1 == "false" { print $3 }' <<< "$releases"; git tag)
revision=1
while grep -qxF "v$version-r$revision" <<< "$taken"; do
    revision=$((revision + 1))
done
tag=v$version-r$revision
old_drafts=$(awk -v prefix="v$version-r" '$1 == "true" && index($3, prefix) == 1 { print $2 }' <<< "$releases")

git fetch --no-tags https://github.com/notscuffed/repkg.git master
upstream=$(git merge-base HEAD FETCH_HEAD)

sed -e "s/@VERSION@/$version/g" -e "s/@UPSTREAM@/$upstream/g" packaging/release_notes.md > "$files/notes.md"
gh release create "$tag" --repo "$GITHUB_REPOSITORY" --draft --target "$GITHUB_SHA" \
    --title "RePKG $version (r$revision)" --notes-file "$files/notes.md" \
    "$files"/RePKG-*

# Only now that the new draft is complete
for id in $old_drafts; do
    gh api -X DELETE "repos/$GITHUB_REPOSITORY/releases/$id"
done

echo "Draft $tag is ready: $GITHUB_SERVER_URL/$GITHUB_REPOSITORY/releases" >> "$GITHUB_STEP_SUMMARY"
