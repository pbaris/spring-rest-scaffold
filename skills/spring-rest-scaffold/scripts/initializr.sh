#!/usr/bin/env bash
# Κατεβάζει το βασικό project από το Spring Initializr (start.spring.io)
# με τα dependencies που αντιστοιχούν στις επιλογές.
#
# Χρήση:
#   initializr.sh --out DIR --group G --artifact A [--name N] [--package P]
#                 [--boot V] [--java 25] [--db none] [--access none|jpa|jdbc]
#                 [--arch clean] [--cqrs no] [--modulith no]
#
# Στο τέλος τυπώνει: deps=<list> boot=<v> java=<v>
# Σε αποτυχία δεν αφήνει τίποτα στο DIR.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
source "$here/lib/options.sh"

INITIALIZR="${INITIALIZR_URL:-https://start.spring.io}"
out="" group="" artifact="" name="" package="" boot="" java=25
db=none access="" arch=clean cqrs=no modulith=no

die() { echo "error: $*" >&2; exit 1; }

while (( $# )); do
    case "$1" in
        --out) out=$2 ;; --group) group=$2 ;; --artifact) artifact=$2 ;;
        --name) name=$2 ;; --package) package=$2 ;; --boot) boot=$2 ;;
        --java) java=$2 ;; --db) db=$2 ;; --access) access=$2 ;;
        --arch) arch=$2 ;; --cqrs) cqrs=$2 ;; --modulith) modulith=$2 ;;
        *) die "unknown option: $1" ;;
    esac
    shift 2 || die "missing value for $1"
done

[[ -n "$out" && -n "$group" && -n "$artifact" ]] || die "--out, --group and --artifact are required"
# Default access: jpa όταν υπάρχει βάση, none όταν δεν υπάρχει.
[[ -n "$access" ]] || { [[ "$db" == none ]] && access=none || access=jpa; }
validate_options "$db" "$access" "$arch" "$cqrs" "$modulith" || exit 1

if [[ -e "$out" ]] && [[ -n "$(ls -A "$out" 2>/dev/null)" ]]; then
    die "$out exists and is not empty; refusing to overwrite"
fi

name=${name:-$artifact}
package=${package:-$(echo "$group.$artifact" | tr -d '-' | tr 'A-Z' 'a-z')}
deps=$(deps_for "$db" "$access" "$modulith")

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [[ -z "$boot" ]]; then
    curl -sSf -H 'Accept: application/vnd.initializr.v2.3+json' \
        "$INITIALIZR/metadata/client" -o "$work/metadata.json" ||
        die "cannot reach $INITIALIZR"
    boot=$(latest_boot4 "$work/metadata.json")
    [[ -n "$boot" ]] || die "no stable Spring Boot 4.x found in Initializr metadata"
fi

params=(
    -d type=maven-project -d language=java -d packaging=jar
    -d bootVersion="$boot" -d javaVersion="$java"
    -d groupId="$group" -d artifactId="$artifact" -d name="$name"
    -d packageName="$package" -d dependencies="$deps"
)

if ! curl -sSf "$INITIALIZR/starter.zip" "${params[@]}" -o "$work/project.zip" 2>/dev/null; then
    # Ξανά χωρίς -f, για να δείξουμε το μήνυμα σφάλματος του Initializr.
    msg=$(curl -sS "$INITIALIZR/starter.zip" "${params[@]}" | jq -r '.message // empty' 2>/dev/null || true)
    die "Initializr rejected the request: ${msg:-unknown error} (boot=$boot java=$java deps=$deps)"
fi

mkdir "$work/project"
unzip -q "$work/project.zip" -d "$work/project"
mkdir -p "$out"
# Το zip περιέχει ήδη έναν φάκελο με το όνομα του artifact· παίρνουμε το περιεχόμενό του.
src="$work/project"
[[ -d "$src/$artifact" ]] && src="$src/$artifact"
cp -a "$src/." "$out/"

echo "deps=$deps boot=$boot java=$java"
