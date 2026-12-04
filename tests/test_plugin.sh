#!/usr/bin/env bash
# The repo is a Claude Code plugin. The marketplace that lists it is another repo (pbaris/claude-plugins), so it
# can list more plugins (offline).
source "$(dirname "$0")/lib.sh"
P="$REPO_ROOT/.claude-plugin/plugin.json"
assert_file "$P"
jq -e . "$P" >/dev/null || fail "plugin.json is not JSON"
assert_no_file "$REPO_ROOT/.claude-plugin/marketplace.json"

skill=$(basename "$SKILL_DIR")
assert_eq "$skill" "$(jq -r .name "$P")" "plugin name is the skill name"
# No version: users get every pushed commit (the commit SHA is the version). A version would freeze them on
# the cached copy until it is bumped.
assert_eq null "$(jq '.version' "$P")" "no version in plugin.json"
# Same licence as the skill, with the text in the repo.
assert_eq "$(sed -n 's/^license: //p' "$SKILL_DIR/SKILL.md")" "$(jq -r .license "$P")" "licence as in SKILL.md"
assert_contains "$REPO_ROOT/LICENSE" '^MIT License$'

# The README installs it from the pbaris marketplace.
assert_contains "$REPO_ROOT/README.md" "^claude plugin marketplace add pbaris/claude-plugins$"
assert_contains "$REPO_ROOT/README.md" "^claude plugin install $skill@pbaris$"

finish
