#!/usr/bin/env bash
# Κάθε επιλογή που δέχονται τα scripts πρέπει να μπορεί να την ορίσει ο χρήστης:
# να τη ρωτάει το SKILL.md (βήμα 1), να την περνάει στις εντολές του και να είναι στο options.md (offline).
source "$(dirname "$0")/lib.sh"
S="$SKILL_DIR/scripts"
SKILL="$SKILL_DIR/SKILL.md"
OPTS="$SKILL_DIR/references/options.md"

# Flags από τα case των scripts (εκτός από όσα συμπληρώνει ο agent μόνος του).
flags=$(grep -ohE -- '--[a-z-]+\)' "$S/initializr.sh" "$S/apply-assets.sh" | tr -d ')' | sort -u |
    grep -vxE -- '--(out|project)')
[[ -n "$flags" ]] || fail "no flags found in scripts"

for f in $flags; do
    assert_contains "$SKILL" "$f( |\]|$)"        # περνάει στις εντολές του SKILL.md
    assert_contains "$OPTS" "$f( |\]|$)"         # περιγράφεται στο options.md
done

# Βήμα 1: η λίστα ερωτήσεων αναφέρει ρητά name και package (όχι «derive»).
step1=$(awk '/^## 1\./{f=1; next} /^## /{f=0} f' "$SKILL")
for o in 'name' 'package' 'groupId' 'artifactId' 'database' 'data access' 'Modulith' 'architecture' 'CQRS' \
    '.editorconfig' 'checkstyle' 'OpenWiki' 'Spring Boot' 'Java'; do
    grep -qF -- "$o" <<<"$step1" || fail "step 1 does not ask for: $o"
done
grep -q 'derive from them' <<<"$step1" && fail "step 1 still says name/package are derived, not asked"

# Οι επιλογές εμφανίζονται ως κουμπιά (structured question tool), με fallback σε κείμενο.
grep -q 'AskUserQuestion' <<<"$step1" || fail "step 1 does not use the structured question tool"
grep -qi 'fallback\|no such tool' <<<"$step1" || fail "step 1 has no text fallback"
grep -q 'multiSelect' <<<"$step1" || fail "project files are not a multi-select question"

finish
