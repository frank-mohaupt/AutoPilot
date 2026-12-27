#!/usr/bin/env bash
set -euo pipefail

tag=${1:?Pass a GitHub release tag.}
if [[ ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Expected a stable release tag in vMAJOR.MINOR.PATCH format." >&2
  exit 1
fi

: "${CF_API_TOKEN:?Set the CurseForge upload token.}"
version=${tag#v}
commit=$(git rev-parse --verify "refs/tags/$tag^{commit}")
toc=$(git show "$commit:AutoPilot.toc" | tr -d '\r')
if ! grep -Fxq "## Version: $version" <<< "$toc"; then
  echo "The tagged AutoPilot.toc version does not match $tag." >&2
  exit 1
fi
if ! grep -Fxq '## Interface: 16001' <<< "$toc"; then
  echo "Update the CurseForge game version mapping for this interface." >&2
  exit 1
fi

notes=$(gh release view "$tag" --json body --jq .body)
files=(AutoPilot.lua AutoPilot.toc AutoPilotIcon.tga)
if git cat-file -e "$commit:HiddenCursor.tga" 2>/dev/null; then
  files+=(HiddenCursor.tga)
elif git show "$commit:AutoPilot.lua" | grep HiddenCursor >/dev/null; then
  echo "Missing HiddenCursor.tga in $tag." >&2
  exit 1
fi
if git cat-file -e "$commit:LICENSE" 2>/dev/null; then
  files+=(LICENSE)
fi
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT
archive="$temp_dir/AutoPilot-$version.zip"
git archive --format=zip --prefix=AutoPilot/ --output="$archive" "$commit" "${files[@]}"
unzip -tq "$archive"

metadata=$(jq -n --arg name "AutoPilot $version" --arg notes "$notes" '{
  displayName: $name,
  changelog: $notes,
  changelogType: "markdown",
  gameVersionNames: ["1.60.1"],
  releaseType: "release"
}')
response=$(curl --fail-with-body --silent --show-error --max-time 120 \
  --header "X-Api-Token: $CF_API_TOKEN" \
  --form-string "metadata=$metadata" \
  --form "file=@$archive;type=application/zip" \
  https://wow.curseforge.com/api/projects/1858796/upload-file)
jq -er '"CurseForge file ID: " + (.id | numbers | tostring)' <<< "$response"
