#!/usr/bin/env bash
# The repo is a Claude Code plugin and its own marketplace (offline).
source "$(dirname "$0")/lib.sh"
P="$REPO_ROOT/.claude-plugin/plugin.json"
M="$REPO_ROOT/.claude-plugin/marketplace.json"
assert_file "$P"
assert_file "$M"
jq -e . "$P" >/dev/null || fail "plugin.json is not JSON"
jq -e . "$M" >/dev/null || fail "marketplace.json is not JSON"

skill=$(basename "$SKILL_DIR")
assert_eq "$skill" "$(jq -r .name "$P")" "plugin name is the skill name"
assert_eq "$skill" "$(jq -r '.plugins[0].name' "$M")" "marketplace entry matches plugin.json"
assert_eq "./" "$(jq -r '.plugins[0].source' "$M")" "plugin is the repo root"
assert_eq 1 "$(jq '.plugins | length' "$M")" "one plugin"
# No version: users get every pushed commit (the commit SHA is the version). A version would freeze them on
# the cached copy until it is bumped.
assert_eq null "$(jq '.version' "$P")" "no version in plugin.json"
assert_eq null "$(jq '.plugins[0].version' "$M")" "no version in the marketplace entry"
# Same licence as the skill, with the text in the repo.
assert_eq "$(sed -n 's/^license: //p' "$SKILL_DIR/SKILL.md")" "$(jq -r .license "$P")" "licence as in SKILL.md"
assert_contains "$REPO_ROOT/LICENSE" '^MIT License$'

# The README installs it from this marketplace.
mk=$(jq -r .name "$M")
assert_contains "$REPO_ROOT/README.md" "^claude plugin marketplace add pbaris/spring-rest-scaffold$"
assert_contains "$REPO_ROOT/README.md" "^claude plugin install $skill@$mk$"

finish
