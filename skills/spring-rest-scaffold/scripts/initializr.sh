#!/usr/bin/env bash
# Downloads the base project from Spring Initializr (start.spring.io)
# with the dependencies that match the options.
#
# Usage:
#   initializr.sh --out DIR --group G --artifact A [--name N] [--package P]
#                 [--boot V] [--java 25] [--db none] [--access none|jpa|jdbc]
#                 [--arch clean] [--cqrs no] [--modulith no] [--observability no]
#                 [--security no] [--keycloak no] [--openapi yes] [--build maven|gradle]
#
# At the end it prints: deps=<list> boot=<v> java=<v>
# On failure it leaves nothing in DIR.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
source "$here/lib/options.sh"

INITIALIZR="${INITIALIZR_URL:-https://start.spring.io}"
out="" group="" artifact="" name="" package="" boot="" java=25
db=none access="" arch=clean cqrs=no modulith=no observability=no security=no build=maven
openapi=yes keycloak=no

die() { echo "error: $*" >&2; exit 1; }

while (( $# )); do
    case "$1" in
        --out) out=$2 ;; --group) group=$2 ;; --artifact) artifact=$2 ;;
        --name) name=$2 ;; --package) package=$2 ;; --boot) boot=$2 ;;
        --java) java=$2 ;; --db) db=$2 ;; --access) access=$2 ;;
        --arch) arch=$2 ;; --cqrs) cqrs=$2 ;; --modulith) modulith=$2 ;;
        --observability) observability=$2 ;; --security) security=$2 ;;
        --build) build=$2 ;; --openapi) openapi=$2 ;; --keycloak) keycloak=$2 ;;
        *) die "unknown option: $1" ;;
    esac
    shift 2 || die "missing value for $1"
done

[[ -n "$out" && -n "$group" && -n "$artifact" ]] || die "--out, --group and --artifact are required"
# Default access: jpa when there is a database, none when there is not.
case $build in
    maven) type=maven-project ;;
    gradle) type=gradle-project-kotlin ;;   # Kotlin DSL: build.gradle.kts
    *) die "--build must be maven or gradle" ;;
esac
[[ -n "$access" ]] || { [[ "$db" == none ]] && access=none || access=jpa; }
validate_options "$db" "$access" "$arch" "$cqrs" "$modulith" "$observability" "$security" \
    "$openapi" "$keycloak" || exit 1

if [[ -e "$out" ]] && [[ -n "$(ls -A "$out" 2>/dev/null)" ]]; then
    die "$out exists and is not empty; refusing to overwrite"
fi

name=${name:-$artifact}
package=${package:-$(echo "$group.$artifact" | tr -d '-' | tr 'A-Z' 'a-z')}
deps=$(deps_for "$db" "$access" "$modulith" "$observability" "$security" "$openapi" "$keycloak")

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [[ -z "$boot" ]]; then
    curl -sSf -H 'Accept: application/vnd.initializr.v2.3+json' \
        "$INITIALIZR/metadata/client" -o "$work/metadata.json" ||
        die "cannot reach $INITIALIZR"
    boot=$(latest_boot4 "$work/metadata.json")
    [[ -n "$boot" ]] || die "no stable Spring Boot 4.x found in Initializr metadata"
fi

# --data-urlencode, not -d: a value with spaces or '&' (e.g. the name) must reach Initializr unchanged.
params=()
# Gradle has no project name: Initializr puts the name in description instead (Maven keeps it in <name>).
for kv in "type=$type" "description=$name" language=java packaging=jar "bootVersion=$boot" "javaVersion=$java" \
    "groupId=$group" "artifactId=$artifact" "name=$name" "packageName=$package" "dependencies=$deps"; do
    params+=(--data-urlencode "$kv")
done

if ! curl -sSf "$INITIALIZR/starter.zip" "${params[@]}" -o "$work/project.zip" 2>/dev/null; then
    # Again without -f, to show Initializr's error message.
    msg=$(curl -sS "$INITIALIZR/starter.zip" "${params[@]}" | jq -r '.message // empty' 2>/dev/null || true)
    die "Initializr rejected the request: ${msg:-unknown error} (boot=$boot java=$java deps=$deps)"
fi

mkdir "$work/project"
unzip -q "$work/project.zip" -d "$work/project"
mkdir -p "$out"
# The zip already holds a folder named after the artifact; we take its contents.
src="$work/project"
[[ -d "$src/$artifact" ]] && src="$src/$artifact"
cp -a "$src/." "$out/"

echo "deps=$deps boot=$boot java=$java"
