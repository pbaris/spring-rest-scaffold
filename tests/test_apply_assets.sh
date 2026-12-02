#!/usr/bin/env bash
# requires: network
# Initializr + apply-assets → το project περνάει ./mvnw verify με το checkstyle του χρήστη.
source "$(dirname "$0")/lib.sh"
S="$SKILL_DIR/scripts"
A="$SKILL_DIR/assets"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# JDK 25: από JAVA25_HOME, αλλιώς από sdkman.
jdk=${JAVA25_HOME:-$(ls -d "$HOME"/.sdkman/candidates/java/25* 2>/dev/null | head -n1)}
[[ -x "$jdk/bin/java" ]] || { fail "JDK 25 not found: set JAVA25_HOME"; finish; }

opts=(--db none --access none --arch clean --cqrs no --modulith no)

# --- Σενάριο Α: όλα ενεργά ---
p="$T/a"
bash "$S/initializr.sh" --out "$p" --group com.acme --artifact demo >/dev/null || fail "initializr failed"
bash "$S/apply-assets.sh" --project "$p" "${opts[@]}" >/dev/null || fail "apply-assets failed"

cmp -s "$A/editorconfig" "$p/.editorconfig" || fail ".editorconfig differs from asset"
cmp -s "$A/checkstyle.xml" "$p/checkstyle.xml" || fail "checkstyle.xml differs from asset"
cmp -s "$A/lombok.config" "$p/lombok.config" || fail "lombok.config differs from asset"
assert_file "$p/AGENTS.md"
assert_eq "@AGENTS.md" "$(cat "$p/CLAUDE.md")" "CLAUDE.md imports AGENTS.md"
assert_contains "$p/pom.xml" 'maven-checkstyle-plugin'
assert_contains "$p/pom.xml" '\$\{project.basedir\}/checkstyle.xml'
assert_contains "$p/src/main/resources/application.properties" '^spring.mvc.problemdetails.enabled=true$'
assert_contains "$p/.vscode/settings.json" 'java.checkstyle.configuration'
assert_contains "$p/.vscode/extensions.json" 'editorconfig.editorconfig'
assert_file "$p/openwiki/INSTRUCTIONS.md"
assert_file "$p/.openwikiignore"
[[ -z "$(grep -rlP '\t' "$p/src" --include='*.java')" ]] || fail "tabs left in java sources"

(cd "$p" && JAVA_HOME="$jdk" ./mvnw -q -B verify > "$T/a.log" 2>&1) ||
    { fail "mvnw verify failed"; tail -40 "$T/a.log"; }

# --- Σενάριο Β: δεύτερη εκτέλεση = καμία αλλαγή ---
bash "$S/apply-assets.sh" --project "$p" "${opts[@]}" >/dev/null || fail "second run failed"
assert_eq 1 "$(grep -c '<artifactId>maven-checkstyle-plugin</artifactId>' "$p/pom.xml")" "checkstyle plugin once"
app=$(find "$p/src/main/java" -name '*Application.java')
assert_eq 1 "$(grep -c 'Entry point of the' "$app")" "javadoc once"
assert_eq 1 "$(grep -c '^spring.mvc.problemdetails.enabled' "$p/src/main/resources/application.properties")" "problemdetails once"

# --- Σενάριο Γ: χωρίς checkstyle και openwiki ---
q="$T/c"
bash "$S/initializr.sh" --out "$q" --group com.acme --artifact demo >/dev/null || fail "initializr failed (c)"
bash "$S/apply-assets.sh" --project "$q" "${opts[@]}" --no-checkstyle --no-openwiki >/dev/null || fail "apply-assets failed (c)"
assert_no_file "$q/checkstyle.xml"
assert_no_file "$q/openwiki/INSTRUCTIONS.md"
assert_no_file "$q/.openwikiignore"
assert_not_contains "$q/pom.xml" 'maven-checkstyle-plugin'
assert_file "$q/.editorconfig"
assert_file "$q/lombok.config"

# --- Σενάριο Δ: με βάση JPA → changelog και ddl-auto ---
r="$T/d"
bash "$S/initializr.sh" --out "$r" --group com.acme --artifact demo --db h2 --access jpa >/dev/null || fail "initializr failed (d)"
bash "$S/apply-assets.sh" --project "$r" --db h2 --access jpa --arch clean --cqrs no --modulith no >/dev/null || fail "apply-assets failed (d)"
assert_file "$r/src/main/resources/db/changelog/db.changelog-master.yaml"
assert_contains "$r/src/main/resources/application.properties" '^spring.jpa.hibernate.ddl-auto=validate$'
assert_no_file "$r/src/main/resources/application.yaml"

# --- Σενάριο Ε: PostgreSQL + Modulith → πίνακας event_publication και δημόσιο TestcontainersConfiguration ---
# (βρέθηκαν στο end-to-end: χωρίς αυτά το ddl-auto=validate σπάει και τα tests σε υποπακέτα δεν κάνουν compile)
m="$T/e"
bash "$S/initializr.sh" --out "$m" --group com.acme --artifact demo --db postgresql --access jpa --modulith yes >/dev/null ||
    fail "initializr failed (e)"
bash "$S/apply-assets.sh" --project "$m" --db postgresql --access jpa --arch clean --cqrs no --modulith yes >/dev/null ||
    fail "apply-assets failed (e)"
cl="$m/src/main/resources/db/changelog"
assert_file "$cl/changes/000-modulith-event-publication.yaml"
assert_contains "$cl/changes/000-modulith-event-publication.yaml" 'tableName: event_publication'
assert_contains "$cl/db.changelog-master.yaml" 'changes/000-modulith-event-publication.yaml'
tc=$(find "$m/src/test" -name TestcontainersConfiguration.java)
assert_contains "$tc" '^public class TestcontainersConfiguration'
# Χωρίς Modulith δεν υπάρχει ο πίνακας.
assert_no_file "$r/src/main/resources/db/changelog/changes/000-modulith-event-publication.yaml"

# --- Προϋπάρχον αρχείο με διαφορετικό περιεχόμενο δεν αντικαθίσταται ---
echo "root = true" > "$q/.editorconfig"
out=$(bash "$S/apply-assets.sh" --project "$q" "${opts[@]}" --no-checkstyle --no-openwiki)
assert_eq "root = true" "$(cat "$q/.editorconfig")" "user file kept"
[[ "$out" == *"skip: .editorconfig exists"* ]] || fail "no skip message: $out"

finish
