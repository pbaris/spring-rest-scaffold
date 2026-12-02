#!/usr/bin/env bash
# Ελέγχει ότι το tests/validate-skill.sh εφαρμόζει το Agent Skills spec.
source "$(dirname "$0")/lib.sh"
V="$REPO_ROOT/tests/validate-skill.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# make_skill DIRNAME FRONTMATTER_LINES BODY
make_skill() {
    mkdir -p "$T/$1"
    printf -- '---\n%s\n---\n%s\n' "$2" "$3" > "$T/$1/SKILL.md"
    echo "$T/$1"
}

good=$(make_skill good-skill $'name: good-skill\ndescription: Does a thing. Use when asked.' 'Body.')
bash "$V" "$good" >/dev/null || fail "valid skill rejected"

assert_fails bash "$V" "$(make_skill other-dir $'name: good-skill\ndescription: x' 'Body.')"
assert_fails bash "$V" "$(make_skill Bad-Name $'name: Bad-Name\ndescription: x' 'Body.')"
assert_fails bash "$V" "$(make_skill bad--name $'name: bad--name\ndescription: x' 'Body.')"
assert_fails bash "$V" "$(make_skill long-desc "name: long-desc
description: $(printf 'a%.0s' {1..1025})" 'Body.')"
assert_fails bash "$V" "$(make_skill tools $'name: tools\ndescription: x\nallowed-tools: Bash' 'Body.')"
assert_fails bash "$V" "$(make_skill model $'name: model\ndescription: x\nmodel: opus' 'Body.')"
assert_fails bash "$V" "$(make_skill too-long $'name: too-long\ndescription: x' "$(seq 1 500)")"
assert_fails bash "$V" "$(make_skill broken-ref $'name: broken-ref\ndescription: x' 'See references/missing.md.')"
assert_fails bash "$V" "$(make_skill no-desc $'name: no-desc' 'Body.')"

bash "$V" "$SKILL_DIR" || fail "real skill is invalid"

finish
