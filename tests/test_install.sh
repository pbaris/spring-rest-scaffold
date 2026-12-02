#!/usr/bin/env bash
# install.sh: symlinks στους φακέλους skills των εργαλείων, σε ψεύτικο HOME (offline).
source "$(dirname "$0")/lib.sh"
H=$(mktemp -d); trap 'rm -rf "$H"' EXIT
inst() { HOME="$H" bash "$REPO_ROOT/install.sh" "$@"; }

inst >/dev/null || fail "install failed"
for d in .claude/skills .agents/skills; do
    link="$H/$d/spring-rest-scaffold"
    [[ -L "$link" ]] || fail "no symlink at $d"
    assert_eq "$SKILL_DIR" "$(readlink "$link")" "$d points to repo skill"
    assert_file "$link/SKILL.md"
done

inst >/dev/null || fail "second install failed (not idempotent)"

# Προϋπάρχων πραγματικός φάκελος: δεν τον αγγίζουμε.
rm "$H/.claude/skills/spring-rest-scaffold"
mkdir "$H/.claude/skills/spring-rest-scaffold"; echo mine > "$H/.claude/skills/spring-rest-scaffold/SKILL.md"
out=$(inst)
[[ "$out" == *skip* ]] || fail "no skip message: $out"
assert_eq "mine" "$(cat "$H/.claude/skills/spring-rest-scaffold/SKILL.md")" "user dir untouched"

inst --uninstall >/dev/null || fail "uninstall failed"
assert_no_file "$H/.agents/skills/spring-rest-scaffold"
assert_file "$H/.claude/skills/spring-rest-scaffold/SKILL.md"   # ο φάκελος του χρήστη μένει

# --target για επιπλέον φάκελο
inst --target "$H/custom" >/dev/null || fail "custom target failed"
[[ -L "$H/custom/spring-rest-scaffold" ]] || fail "no symlink in custom target"

finish
