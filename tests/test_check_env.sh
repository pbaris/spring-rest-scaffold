#!/usr/bin/env bash
# check-env.sh: σταματάει νωρίς με καθαρό μήνυμα όταν λείπει JDK ή Docker (offline, με ψεύτικα εργαλεία).
source "$(dirname "$0")/lib.sh"
C="$SKILL_DIR/scripts/check-env.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# fake_bin DIR NAME SCRIPT_BODY
fake_bin() { mkdir -p "$1"; printf '#!/usr/bin/env bash\n%s\n' "$3" > "$1/$2"; chmod +x "$1/$2"; }

# Βασικά εργαλεία που πρέπει να υπάρχουν, ως ψεύτικα που απλώς πετυχαίνουν.
for tool in curl unzip jq git; do fake_bin "$T/base" "$tool" 'exit 0'; done
fake_bin "$T/j21" java 'echo "openjdk version \"21.0.2\" 2024-01-16" >&2'
fake_bin "$T/j25" java 'echo "openjdk version \"25.0.2\" 2026-01-20" >&2'
fake_bin "$T/nodocker" docker 'exit 1'
fake_bin "$T/docker" docker 'exit 0'

run() { # PATH_DIRS... -- ARGS
    local path=""
    while [[ $1 != -- ]]; do path+="$1:"; shift; done; shift
    env -i HOME="$HOME" PATH="${path}/usr/bin:/bin" bash "$C" "$@"
}

out=$(run "$T/base" "$T/j21" -- --java 25 2>&1) && fail "java 21 accepted for --java 25"
[[ "$out" == *JAVA_HOME* ]] || fail "no JAVA_HOME hint: $out"

run "$T/base" "$T/j25" -- --java 25 >/dev/null 2>&1 || fail "java 25 rejected"

out=$(run "$T/base" "$T/j25" "$T/nodocker" -- --java 25 --needs-docker yes 2>&1) && fail "missing docker accepted"
[[ "$out" == *Docker* ]] || fail "no Docker message: $out"

run "$T/base" "$T/j25" "$T/docker" -- --java 25 --needs-docker yes >/dev/null 2>&1 || fail "working docker rejected"
run "$T/base" "$T/j25" "$T/nodocker" -- --java 25 --needs-docker no >/dev/null 2>&1 || fail "docker checked when not needed"

# JAVA_HOME έχει προτεραιότητα από το java στο PATH.
mkdir -p "$T/home25/bin"; cp "$T/j25/java" "$T/home25/bin/java"
env -i HOME="$HOME" PATH="$T/base:$T/j21:/usr/bin:/bin" JAVA_HOME="$T/home25" bash "$C" --java 25 >/dev/null 2>&1 ||
    fail "JAVA_HOME 25 ignored"

finish
