#!/usr/bin/env bash
# error_handling_version: the starter version for a Spring Boot version, from the compatibility table in the
# starter's README.adoc (offline, with a copy of the table).
source "$(dirname "$0")/lib.sh"
source "$SKILL_DIR/scripts/lib/error_handling.sh"
TABLE="$REPO_ROOT/tests/fixtures/error-handling-readme.adoc"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# A Boot minor in the table: the newest starter for it.
assert_eq "5.2.0 exact" "$(error_handling_version 4.1.3 "$TABLE")" "boot 4.1"
assert_eq "5.1.1 exact" "$(error_handling_version 4.0.5 "$TABLE")" "boot 4.0: newest of three rows"
# A cell with several minors, and a cell with a whole major (3.x).
assert_eq "4.7.0 exact" "$(error_handling_version 3.5.2 "$TABLE")" "boot 3.5 in a list"
assert_eq "4.6.0 exact" "$(error_handling_version 3.4.0 "$TABLE")" "boot 3.4 in a list"
assert_eq "4.3.0 exact" "$(error_handling_version 3.1.0 "$TABLE")" "boot 3.1 through 3.x"
# A Boot minor not in the table yet: the starter of the nearest older minor of the same major.
assert_eq "5.2.0 nearest" "$(error_handling_version 4.2.0 "$TABLE")" "boot 4.2 not listed yet"
# No row for the major at all, or no table: nothing.
assert_eq "" "$(error_handling_version 5.0.0 "$TABLE")" "boot 5 not listed"
printf 'no table here\n' > "$T/empty.adoc"
assert_eq "" "$(error_handling_version 4.2.0 "$T/empty.adoc")" "no table"

# When the table gets a row for 4.2.x, that row wins.
awk '{ print }
     /^\|error-handling-spring-boot-starter \|Spring Boot/ {
         print ""
         print "|https://github.com/wimdeblauwe/error-handling-spring-boot-starter/releases/tag/5.3.0[5.3.0]"
         print "|4.2.x"
         print "|17"
         print "|https://wimdeblauwe.github.io/error-handling-spring-boot-starter/5.3.0/[Documentation 5.3.0]"
     }' "$TABLE" > "$T/newer.adoc"
assert_eq "5.3.0 exact" "$(error_handling_version 4.2.0 "$T/newer.adoc")" "boot 4.2 listed"
assert_eq "5.2.0 exact" "$(error_handling_version 4.1.0 "$T/newer.adoc")" "boot 4.1 still 5.2.0"
# Pre-releases are never picked.
sed 's/tag\/5.3.0\[5.3.0\]/tag\/5.3.0-rc.1[5.3.0-rc.1]/' "$T/newer.adoc" > "$T/rc.adoc"
assert_eq "5.2.0 nearest" "$(error_handling_version 4.2.0 "$T/rc.adoc")" "release candidate skipped"

finish
