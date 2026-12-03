#!/usr/bin/env bash
# Options → dependencies and combination rules (offline).
source "$(dirname "$0")/lib.sh"
source "$SKILL_DIR/scripts/lib/options.sh"

BASE="web,actuator,validation,lombok,springdoc-openapi"
assert_eq "$BASE" "$(deps_for none none no)" "no db"
assert_eq "$BASE,postgresql,data-jpa,liquibase,testcontainers,docker-compose" "$(deps_for postgresql jpa no)" "postgres jpa"
# Spring Boot has no Docker Compose support for Db2: Initializr would write an empty compose.yaml.
assert_eq "$BASE,db2,data-jdbc,liquibase,testcontainers" "$(deps_for db2 jdbc no)" "db2 has no docker-compose"
uses_compose postgresql || fail "postgresql should use Docker Compose"
uses_compose h2 && fail "h2 should not use Docker Compose"
uses_compose db2 && fail "db2 should not use Docker Compose"
assert_eq "$BASE,h2,data-jdbc,liquibase,modulith" "$(deps_for h2 jdbc yes)" "h2 has no testcontainers"
assert_eq "$BASE,modulith" "$(deps_for none none yes)" "modulith without db"
# Observability: Prometheus metrics, OpenTelemetry traces, and Docker Compose for the local Grafana stack.
assert_eq "$BASE,prometheus,opentelemetry,docker-compose" "$(deps_for none none no yes)" "observability without db"
assert_eq "$BASE,postgresql,data-jpa,liquibase,testcontainers,docker-compose,prometheus,opentelemetry" \
    "$(deps_for postgresql jpa no yes)" "observability with postgres: docker-compose once"
assert_eq "$BASE" "$(deps_for none none no no)" "observability no"
assert_fails validate_options none none clean no no maybe   # observability not yes/no
validate_options postgresql jpa clean no no yes || fail "observability rejected"
# Spring Security: OAuth2 resource server. Keycloak (optional) adds Docker Compose for the local server.
assert_eq "$BASE,oauth2-resource-server" "$(deps_for none none no no yes)" "security without keycloak"
assert_eq "$BASE,oauth2-resource-server,docker-compose" "$(deps_for none none no no yes yes yes)" \
    "security with keycloak"
assert_eq "$BASE,postgresql,data-jpa,liquibase,testcontainers,docker-compose,prometheus,opentelemetry,oauth2-resource-server" \
    "$(deps_for postgresql jpa no yes yes yes yes)" "keycloak with postgres and observability: docker-compose once"
assert_fails validate_options none none clean no no no maybe   # security not yes/no
validate_options none none clean no no no yes || fail "security rejected"
validate_options none none clean no no no yes yes yes || fail "security with keycloak rejected"
assert_fails validate_options none none clean no no no no yes yes   # keycloak without security
assert_fails validate_options none none clean no no no yes yes maybe # keycloak not yes/no
msg=$(validate_options none none clean no no no no yes yes 2>&1)
[[ "$msg" == *"Keycloak requires Spring Security"* ]] || fail "Keycloak message unclear: $msg"
# OpenAPI (springdoc, Swagger UI) is optional; on by default.
assert_eq "web,actuator,validation,lombok" "$(deps_for none none no no no no)" "no openapi"
assert_eq "web,actuator,validation,lombok,postgresql,data-jpa,liquibase,testcontainers,docker-compose" \
    "$(deps_for postgresql jpa no no no no)" "no openapi with postgres"
assert_fails validate_options none none clean no no no no maybe   # openapi not yes/no
validate_options none none clean no no no no no || fail "openapi no rejected"

assert_fails validate_options none none clean yes no         # CQRS without a database
assert_fails validate_options sqlite jpa clean no no         # sqlite not offered
assert_fails validate_options postgresql none clean no no    # database without access
assert_fails validate_options none jpa clean no no           # access without a database
assert_fails validate_options postgresql jpa hexagonal no no # unknown architecture
assert_fails validate_options postgresql jpa clean maybe no  # CQRS not yes/no
validate_options postgresql jpa clean yes yes || fail "valid combo rejected"
validate_options none none layered no no || fail "minimal combo rejected"

msg=$(validate_options none none clean yes no 2>&1)
[[ "$msg" == *"CQRS requires a database"* ]] || fail "CQRS message unclear: $msg"

is_embedded h2 || fail "h2 should be embedded"
assert_fails is_embedded postgresql

# Container images: pinned to a major or LTS line, never :latest.
[[ -n "$PINNED_IMAGES" ]] || fail "no pinned images"
for img in $PINNED_IMAGES; do
    [[ "$img" == *:* && "${img##*:}" != latest ]] || fail "image not pinned: $img"
done
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
printf "    image: 'postgres:latest'\n    image: 'mcr.microsoft.com/mssql/server:latest'\n" > "$T/compose.yaml"
printf 'new MySQLContainer(DockerImageName.parse("mysql:latest"));\nfoo:latest\n' > "$T/Tc.java"
pin_images "$T/compose.yaml" "$T/Tc.java"
assert_not_contains "$T/compose.yaml" ':latest'
assert_contains "$T/compose.yaml" "image: 'postgres:[0-9]+'"
assert_contains "$T/compose.yaml" "mssql/server:20[0-9]{2}-latest'"
assert_contains "$T/Tc.java" 'parse\("mysql:[0-9.]+"\)'
assert_contains "$T/Tc.java" '^foo:latest$'   # images we do not know stay as they are

assert_eq "4.2.0" "$(latest_boot4 "$REPO_ROOT/tests/fixtures/metadata.json")" "latest stable 4.x"

finish
