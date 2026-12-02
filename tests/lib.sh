#!/usr/bin/env bash
# Μικρά assert helpers για τα bash tests. Κάνε `source` αυτό το αρχείο.
# Κάθε assert τυπώνει "FAIL: <μήνυμα>" και αυξάνει το FAILURES· δεν τερματίζει,
# ώστε ένα test να δείχνει όλες τις αποτυχίες του μαζί.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILL_DIR="$REPO_ROOT/skills/spring-rest-scaffold"
FAILURES=0

fail() { echo "FAIL: $*"; FAILURES=$((FAILURES + 1)); return 1; }

assert_eq() { # EXPECTED ACTUAL MSG
    [[ "$1" == "$2" ]] || fail "$3 (expected '$1', got '$2')"
}

assert_file() { [[ -e "$1" ]] || fail "missing file: $1"; }

assert_no_file() { [[ ! -e "$1" ]] || fail "unexpected file: $1"; }

assert_contains() { # FILE PATTERN
    grep -qE -- "$2" "$1" 2>/dev/null || fail "$1 does not contain /$2/"
}

assert_not_contains() { # FILE PATTERN
    ! grep -qE -- "$2" "$1" 2>/dev/null || fail "$1 unexpectedly contains /$2/"
}

assert_fails() { # CMD... — περνάει αν η εντολή αποτύχει
    if "$@" >/dev/null 2>&1; then fail "expected failure: $*"; fi
    return 0
}

# Καλείται στο τέλος κάθε test αρχείου.
finish() {
    if (( FAILURES > 0 )); then echo "$FAILURES assertion(s) failed"; exit 1; fi
    exit 0
}
