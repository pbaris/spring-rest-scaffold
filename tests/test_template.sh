#!/usr/bin/env bash
# render_template: κρατάει μόνο τα blocks των flags που δόθηκαν (offline).
source "$(dirname "$0")/lib.sh"
source "$SKILL_DIR/scripts/lib/template.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

cat > "$T/t" <<'EOF'
A
<!-- if:db -->
B
<!-- endif:db -->
<!-- if:cqrs -->
C
<!-- endif:cqrs -->
EOF

assert_eq $'A\nB' "$(render_template "$T/t" db)" "db block kept"
assert_eq "A" "$(render_template "$T/t")" "no flags"
assert_eq $'A\nB\nC' "$(render_template "$T/t" cqrs db)" "flag order does not matter"
render_template "$T/t" db cqrs > "$T/out"
assert_not_contains "$T/out" '<!--'

cat > "$T/nested" <<'EOF'
<!-- if:db -->
<!-- if:cqrs -->
X
<!-- endif:cqrs -->
<!-- endif:db -->
EOF
assert_fails render_template "$T/nested" db cqrs

cat > "$T/unclosed" <<'EOF'
<!-- if:db -->
X
EOF
assert_fails render_template "$T/unclosed" db

finish
