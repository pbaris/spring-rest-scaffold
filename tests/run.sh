#!/usr/bin/env bash
# Runs every tests/test_*.sh. With --offline it skips the ones marked "# requires: network".
set -u
cd "$(dirname "$0")"
offline=0
[[ "${1:-}" == "--offline" ]] && offline=1

passed=0 failed=0 skipped=0
for t in test_*.sh; do
    if (( offline )) && grep -q '^# requires: network' "$t"; then
        echo "SKIP $t (network)"; skipped=$((skipped + 1)); continue
    fi
    if out=$(bash "$t" 2>&1); then
        echo "PASS $t"; passed=$((passed + 1))
    else
        echo "FAIL $t"; echo "$out" | sed 's/^/    /'; failed=$((failed + 1))
    fi
done
echo "$passed passed, $failed failed, $skipped skipped"
(( failed == 0 ))
