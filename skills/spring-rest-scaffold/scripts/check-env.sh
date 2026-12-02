#!/usr/bin/env bash
# Ελέγχει το περιβάλλον πριν το scaffold, ώστε να αποτύχουμε νωρίς με καθαρό μήνυμα
# αντί για ακατανόητο σφάλμα του Maven στο τέλος.
#
# Χρήση: check-env.sh --java 25 [--needs-docker yes|no]
set -uo pipefail
java_min=25 needs_docker=no
while (( $# )); do
    case "$1" in
        --java) java_min=$2 ;; --needs-docker) needs_docker=$2 ;;
        *) echo "error: unknown option: $1" >&2; exit 2 ;;
    esac
    shift 2
done

problems=0
problem() { echo "PROBLEM: $*"; problems=$((problems + 1)); }

for tool in curl unzip jq git; do
    command -v "$tool" >/dev/null || problem "'$tool' is not installed"
done

# Το Maven wrapper χρησιμοποιεί το JAVA_HOME αν υπάρχει, αλλιώς το java στο PATH.
java_bin=java
[[ -n "${JAVA_HOME:-}" ]] && java_bin="$JAVA_HOME/bin/java"
if ! version=$("$java_bin" -version 2>&1); then
    problem "no Java found. Set JAVA_HOME to a JDK >= $java_min"
else
    major=$(sed -n 's/.*version "\([0-9]*\).*/\1/p' <<<"$version" | head -n1)
    if [[ -z "$major" ]] || (( major < java_min )); then
        hint=$(ls -d "$HOME"/.sdkman/candidates/java/"$java_min"* 2>/dev/null | head -n1)
        problem "Java ${major:-?} found ($java_bin), need >= $java_min. Set JAVA_HOME to a JDK >= $java_min${hint:+, e.g. export JAVA_HOME=$hint}"
    fi
fi

if [[ "$needs_docker" == yes ]] && ! docker info >/dev/null 2>&1; then
    problem "Docker is not running. Tests for this database use Testcontainers and need Docker"
fi

(( problems == 0 )) || exit 1
echo "environment ok: java >= $java_min$([[ $needs_docker == yes ]] && echo ', docker running')"
