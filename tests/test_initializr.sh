#!/usr/bin/env bash
# requires: network
# Downloads real projects from start.spring.io.
source "$(dirname "$0")/lib.sh"
I="$SKILL_DIR/scripts/initializr.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
common=(--group com.acme --artifact demo-app)

# 1. No database
bash "$I" --out "$T/a" "${common[@]}" --db none >/dev/null || fail "no-db scaffold failed"
assert_file "$T/a/pom.xml"
assert_file "$T/a/mvnw"
assert_contains "$T/a/pom.xml" '<java.version>25</java.version>'
assert_contains "$T/a/pom.xml" 'springdoc-openapi-starter-webmvc-ui'
assert_contains "$T/a/pom.xml" 'lombok'
assert_not_contains "$T/a/pom.xml" 'testcontainers'
assert_no_file "$T/a/src/main/resources/application.yaml"
assert_file "$T/a/src/main/resources/application.properties"
assert_file "$T/a/src/main/java/com/acme/demoapp/DemoAppApplication.java"

# 2. PostgreSQL + JPA + Modulith
out=$(bash "$I" --out "$T/b" "${common[@]}" --db postgresql --access jpa --modulith yes) || fail "postgres scaffold failed"
[[ "$out" == *"deps="*"boot=4."*"java=25"* ]] || fail "summary line missing: $out"
assert_contains "$T/b/pom.xml" 'spring-boot-starter-data-jpa'
assert_contains "$T/b/pom.xml" 'spring-boot-starter-liquibase'
assert_contains "$T/b/pom.xml" 'testcontainers'
assert_contains "$T/b/pom.xml" 'spring-modulith'
assert_contains "$T/b/pom.xml" 'spring-boot-docker-compose'
assert_contains "$T/b/compose.yaml" 'postgres'
[[ -n "$(find "$T/b/src/test" -name TestcontainersConfiguration.java)" ]] || fail "no TestcontainersConfiguration"

# 3. H2 + JDBC: embedded, no testcontainers
bash "$I" --out "$T/c" "${common[@]}" --db h2 --access jdbc >/dev/null || fail "h2 scaffold failed"
assert_contains "$T/c/pom.xml" 'spring-boot-starter-data-jdbc'
assert_not_contains "$T/c/pom.xml" 'testcontainers'

# 4. The directory exists and is not empty → refused, nothing changed
mkdir -p "$T/d"; echo keep > "$T/d/mine.txt"
assert_fails bash "$I" --out "$T/d" "${common[@]}"
assert_eq "keep" "$(cat "$T/d/mine.txt")" "existing file untouched"
assert_no_file "$T/d/pom.xml"

# 5. Initializr rejects the request → nothing is left behind and its message is shown
err=$(bash "$I" --out "$T/e" "${common[@]}" --boot 9.9.9 2>&1) && fail "bad boot accepted"
assert_no_file "$T/e"
[[ "$err" == *"9.9.9"* ]] || fail "initializr error not shown: $err"

# 6. Combination not allowed → fails before any network call
err=$(bash "$I" --out "$T/f" "${common[@]}" --db none --cqrs yes 2>&1) && fail "cqrs without db accepted"
[[ "$err" == *"CQRS requires a database"* ]] || fail "wrong message: $err"
assert_no_file "$T/f"

# 7. The user sets name and package → they are applied
bash "$I" --out "$T/g" "${common[@]}" --name orders --package com.acme.shop.orders >/dev/null ||
    fail "custom name/package scaffold failed"
assert_contains "$T/g/pom.xml" '<name>orders</name>'
assert_file "$T/g/src/main/java/com/acme/shop/orders/OrdersApplication.java"
assert_no_file "$T/g/src/main/java/com/acme/demoapp"

# 8. A name with spaces and special characters reaches Initializr unchanged (URL-encoded)
bash "$I" --out "$T/h" "${common[@]}" --name 'Order Service & Co' >/dev/null || fail "name with spaces failed"
assert_contains "$T/h/pom.xml" '<name>Order Service &amp; Co</name>'

# 9. Gradle (Kotlin DSL): the name goes into description, Gradle has no project name of its own
bash "$I" --out "$T/i" "${common[@]}" --build gradle --name 'Order Service' --db postgresql --access jpa >/dev/null ||
    fail "gradle scaffold failed"
assert_file "$T/i/build.gradle.kts"
assert_file "$T/i/gradlew"
assert_no_file "$T/i/pom.xml"
assert_contains "$T/i/build.gradle.kts" 'JavaLanguageVersion.of\(25\)'
assert_contains "$T/i/build.gradle.kts" '^description = "Order Service"$'
assert_contains "$T/i/build.gradle.kts" 'spring-boot-docker-compose'
assert_contains "$T/i/settings.gradle.kts" 'rootProject.name = "demo-app"'
assert_fails bash "$I" --out "$T/j" "${common[@]}" --build ant

finish
