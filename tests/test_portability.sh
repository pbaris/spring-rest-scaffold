#!/usr/bin/env bash
# requires: network
# Τα scripts δουλεύουν και χωρίς GNU-only επιλογές (macOS/BSD): εδώ ψεύτικα grep/sed
# απορρίπτουν τα grep -P / grep -Z / sed -i, όπως θα έκαναν τα εργαλεία του macOS.
source "$(dirname "$0")/lib.sh"
S="$SKILL_DIR/scripts"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

mkdir -p "$T/bsd"
cat > "$T/bsd/grep" <<'EOF'
#!/usr/bin/env bash
for a in "$@"; do
    [[ "$a" == --* ]] && continue
    [[ "$a" =~ ^-[a-zA-Z]*[PZ] ]] && { echo "grep: GNU-only option $a" >&2; exit 2; }
    [[ "$a" == -* ]] || break
done
exec /usr/bin/grep "$@"
EOF
cat > "$T/bsd/sed" <<'EOF'
#!/usr/bin/env bash
for a in "$@"; do [[ "$a" == -i* ]] && { echo "sed: -i not portable" >&2; exit 2; }; done
exec /usr/bin/sed "$@"
EOF
chmod +x "$T/bsd/grep" "$T/bsd/sed"

p="$T/p"
bash "$S/initializr.sh" --out "$p" --group com.acme --artifact demo --db postgresql --access jpa >/dev/null ||
    fail "initializr failed"
PATH="$T/bsd:$PATH" bash "$S/apply-assets.sh" --project "$p" --db postgresql --access jpa --arch clean \
    --cqrs no --modulith no > "$T/out" 2> "$T/err" || { fail "apply-assets failed with BSD-like tools"; cat "$T/err"; }
assert_not_contains "$T/err" 'GNU-only|not portable'

[[ -z "$(/usr/bin/grep -rl "$(printf '\t')" "$p/src" --include='*.java')" ]] || fail "tabs left in java sources"
assert_contains "$(find "$p/src/main/java" -name '*Application.java')" 'Entry point of the demo application'
assert_contains "$(find "$p/src/test" -name TestcontainersConfiguration.java)" '^public class TestcontainersConfiguration'
assert_contains "$p/src/main/resources/application.properties" '^spring.jpa.hibernate.ddl-auto=validate$'

finish
