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
# The directory and the name are fixed: the user cannot change them.
grep -q 'the user cannot change them, so never ask for them' <<<"$step1" || fail "step 1 lets the user change directory and name"
grep -qE '^- name: always the artifactId$' <<<"$step1" || fail "step 1 does not fix the name to the artifactId"
grep -qE '^- target directory: the current folder if it is empty, otherwise `\./<artifactId>`$' <<<"$step1" ||
    fail "step 1 does not fix the target directory"
# "Change" opens questions with the tool, one per value, not a request to type in the chat.
grep -q 'never as a plain-text request in the chat' <<<"$step1" ||
    fail "Change is not asked with the structured question tool"
grep -qE 'groupId, artifactId, package, one question per value' <<<"$step1" || fail "Change in Project does not ask the three values"
# ... right after the Change answer, before the other options: Project is asked alone, first.
grep -qE '^1\. \*\*Project\*\* \(alone\)' <<<"$step1" || fail "Project is not asked alone, first"
grep -q 'followed at once by its own' <<<"$step1" || fail "Change values are not asked right after Change"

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
