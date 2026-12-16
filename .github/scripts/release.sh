#!/bin/sh
# Creates the tag and the GitHub release of the plugins' version when `master` carries a version that has none yet.
# Called by .github/workflows/release.yml on every push to master; safe to run again (it does nothing when the tag exists).
#
#   GH_REPO=Buivo/buivo-plugins GITHUB_SHA=<commit> .github/scripts/release.sh
set -eu

version_of() { jq -r .version "$1"; }
claude=$(version_of plugins/buivo-claude/.claude-plugin/plugin.json)
cursor=$(version_of plugins/buivo-cursor/.cursor-plugin/plugin.json)
codex=$(version_of plugins/buivo-codex/.codex-plugin/plugin.json)
if [ "$claude" != "$cursor" ] || [ "$claude" != "$codex" ]; then
  echo "release: the three plugins must share one version (claude $claude, cursor $cursor, codex $codex)" >&2
  exit 1
fi
version=$claude
tag="v$version"

if gh release view "$tag" >/dev/null 2>&1; then
  echo "release: $tag already has a release; nothing to do"
  exit 0
fi

notes=$(mktemp)
awk -v v="$version" '$0 ~ "^## " v " " {on=1; next} on && /^## / {exit} on {print}' CHANGELOG.md | sed '/./,$!d' > "$notes"
if [ ! -s "$notes" ]; then
  echo "release: CHANGELOG.md has no section '## $version'; add it before the version reaches master" >&2
  exit 1
fi

gh release create "$tag" --target "${GITHUB_SHA:?GITHUB_SHA is not set}" --title "Buivo plugins $version" --notes-file "$notes" --latest
echo "release: created $tag"
