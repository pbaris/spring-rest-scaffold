#!/usr/bin/env bash
# Small assert helpers for the bash tests. `source` this file.
# Each assert prints "FAIL: <message>" and increments FAILURES; it does not exit,
# so a test shows all of its failures at once.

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

assert_fails() { # CMD... — passes if the command fails
    if "$@" >/dev/null 2>&1; then fail "expected failure: $*"; fi
    return 0
}

# Called at the end of every test file.
finish() {
    if (( FAILURES > 0 )); then echo "$FAILURES assertion(s) failed"; exit 1; fi
    exit 0
}

# Testcontainers needs a Docker engine that runs Linux containers (a Windows runner's Docker runs Windows ones).
linux_docker() { [[ "$(docker info --format '{{.OSType}}' 2>/dev/null)" == linux ]]; }

# file:// URL of a local file. Git Bash's curl is a Windows program: it needs file:///C:/..., not /tmp/...
file_url() {
    if command -v cygpath >/dev/null; then echo "file:///$(cygpath -m "$1")"; else echo "file://$1"; fi
}
