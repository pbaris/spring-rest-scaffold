#!/usr/bin/env bash
# Every option the scripts accept must be settable by the user:
# SKILL.md asks for it (step 1), passes it in its commands, and options.md lists it (offline).
source "$(dirname "$0")/lib.sh"
S="$SKILL_DIR/scripts"
SKILL="$SKILL_DIR/SKILL.md"
OPTS="$SKILL_DIR/references/options.md"

# Flags from the scripts' case statements (except the ones the agent fills in itself).
flags=$(grep -ohE -- '--[a-z-]+\)' "$S/initializr.sh" "$S/apply-assets.sh" | tr -d ')' | sort -u |
    grep -vxE -- '--(out|project)')
[[ -n "$flags" ]] || fail "no flags found in scripts"

for f in $flags; do
    assert_contains "$SKILL" "$f( |\]|$)"        # passed in the SKILL.md commands
    assert_contains "$OPTS" "$f( |\]|$)"         # described in options.md
done

# Step 1: the question list names name and package explicitly (not "derived").
step1=$(awk '/^## 1\./{f=1; next} /^## /{f=0} f' "$SKILL")
for o in 'name' 'package' 'groupId' 'artifactId' 'database' 'data access' 'Modulith' 'architecture' 'CQRS' \
    '.editorconfig' 'checkstyle' 'OpenWiki' 'GitHub Actions' 'Observability' 'Spring Security' 'Keycloak' 'OpenAPI' 'error handling' 'Spring Boot' 'Java' 'Gradle'; do
    grep -qF -- "$o" <<<"$step1" || fail "step 1 does not ask for: $o"
done
grep -q 'derive from them' <<<"$step1" && fail "step 1 still says name/package are derived, not asked"

# Options are shown as buttons (structured question tool), with a text fallback.
grep -q 'AskUserQuestion' <<<"$step1" || fail "step 1 does not use the structured question tool"
grep -qi 'fallback\|no such tool' <<<"$step1" || fail "step 1 has no text fallback"
grep -q 'multiSelect' <<<"$step1" || fail "project files are not a multi-select question"

# The plugin README lists every option with its default, in a table.
readme_opts=$(awk '/^## Options$/{f=1; next} /^## /{f=0} f' "$REPO_ROOT/README.md")
[[ -n "$readme_opts" ]] || fail "README has no '## Options' section"
for o in 'Target directory' 'groupId' 'artifactId' 'name' 'package' 'Spring Boot' 'Java' 'Build tool' 'Database' 'Data access' \
    'Spring Modulith' 'Architecture' 'CQRS' '.editorconfig' 'Checkstyle' 'OpenWiki' 'CI' 'Observability' 'Spring Security' 'Keycloak' 'OpenAPI' 'Error handling'; do
    grep -qE -- "^\| \`?$o\`? \|" <<<"$readme_opts" || fail "README options table has no row for: $o"
done

finish
