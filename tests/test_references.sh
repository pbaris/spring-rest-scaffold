#!/usr/bin/env bash
# requires: network
# Κάθε παράδειγμα Java στα references περνάει το checkstyle.xml του χρήστη.
# Αν ένα παράδειγμα παραβιάζει τους κανόνες, ο agent θα το αντιγράψει και θα σπάσει το build.
source "$(dirname "$0")/lib.sh"
S="$SKILL_DIR/scripts"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
jdk=${JAVA25_HOME:-$(ls -d "$HOME"/.sdkman/candidates/java/25* 2>/dev/null | head -n1)}
[[ -x "$jdk/bin/java" ]] || { fail "JDK 25 not found: set JAVA25_HOME"; finish; }

p="$T/p"
bash "$S/initializr.sh" --out "$p" --group com.acme --artifact app >/dev/null || fail "initializr failed"
bash "$S/apply-assets.sh" --project "$p" --db none --access none --arch clean --cqrs no --modulith no >/dev/null

# Βγάζει κάθε ```java block σε αρχείο, με βάση το package και το όνομα του τύπου.
mkdir -p "$T/blocks"
count=0
for md in "$SKILL_DIR"/references/*.md; do
    awk -v dir="$T/blocks" -v base="$(basename "$md" .md)" '
        /^```java$/ { n++; f = dir "/" base "-" n ".java"; inb = 1; next }
        /^```$/ && inb { inb = 0; close(f); next }
        inb { print > f }
    ' "$md"
done
for b in "$T"/blocks/*.java; do
    [[ -e "$b" ]] || continue
    pkg=$(sed -n 's/^package \(.*\);/\1/p' "$b")
    type=$(grep -oE '(class|record|interface|enum) [A-Z][A-Za-z0-9]*' "$b" | head -n1 | awk '{print $2}')
    [[ -n "$pkg" && -n "$type" ]] || { fail "example without package/type: $b"; continue; }
    tree=main; [[ "$type" == *Tests ]] && tree=test
    dest="$p/src/$tree/java/${pkg//.//}/$type.java"
    mkdir -p "$(dirname "$dest")"; cp "$b" "$dest"; count=$((count + 1))
done
(( count >= 6 )) || fail "expected at least 6 java examples, found $count"

(cd "$p" && JAVA_HOME="$jdk" ./mvnw -q -B checkstyle:check > "$T/cs.log" 2>&1) ||
    { fail "examples violate checkstyle"; grep -E '^\[(ERROR|WARN)' "$T/cs.log" | head -20; }

finish
