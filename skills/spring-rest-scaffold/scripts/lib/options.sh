#!/usr/bin/env bash
# The scaffold options and how they map to Spring Initializr dependencies.
# This file is `source`d; it has no side effects.
#
# To add an option: change it here, in tests/test_options.sh
# and in references/options.md.

# Always included, in every project.
BASE_DEPS="web,actuator,validation,lombok"

# Databases we offer (Initializr ids). sqlite is left out:
# Hibernate and Liquibase do not support it well.
SUPPORTED_DBS="none postgresql mysql mariadb sqlserver oracle db2 h2 hsql derby"

# Embedded databases run inside the JVM, so they need no Testcontainers/Docker.
EMBEDDED_DBS="h2 hsql derby"

_in_list() { # VALUE "LIST"
    [[ " $2 " == *" $1 "* ]]
}

# Databases Spring Boot can start with Docker Compose for `spring-boot:run` (compose.yaml from Initializr).
# Db2 is missing: Boot has no Compose support for it, so it runs with Testcontainers only.
COMPOSE_DBS="postgresql mysql mariadb sqlserver oracle"

# Container images, pinned: Initializr writes :latest, which can jump to a new major on any run. A major or LTS
# line still gets security patches. Db2 and Keycloak are pinned in their own assets.
PINNED_IMAGES="postgres:19 mysql:9.7 mariadb:12.3 mcr.microsoft.com/mssql/server:2025-latest gvenzl/oracle-free:23
grafana/otel-lgtm:0.41.2"

# pin_images FILE... → replaces <image>:latest with the pinned tag, for the images above (in place).
pin_images() {
    local f img
    for f in "$@"; do
        [[ -f "$f" ]] || continue
        for img in $PINNED_IMAGES; do
            sed "s#\(['\"]\)${img%:*}:latest\(['\"]\)#\1${img}\2#g" "$f" > "$f.tmp" && mv "$f.tmp" "$f"
        done
    done
}

is_embedded() { _in_list "$1" "$EMBEDDED_DBS"; }
uses_compose() { _in_list "$1" "$COMPOSE_DBS"; }

# validate_options DB ACCESS ARCH CQRS MODULITH [OBSERVABILITY=no] [SECURITY=no] [OPENAPI=yes] [KEYCLOAK=no]
# Returns 0 if the combination is allowed, otherwise prints the reason to stderr.
validate_options() {
    local db=$1 access=$2 arch=$3 cqrs=$4 modulith=$5 observability=${6:-no} security=${7:-no}
    local openapi=${8:-yes} keycloak=${9:-no}
    _in_list "$db" "$SUPPORTED_DBS" ||
        { echo "Unsupported database '$db'. Allowed: $SUPPORTED_DBS" >&2; return 1; }
    _in_list "$arch" "layered clean" ||
        { echo "Unknown architecture '$arch'. Allowed: layered clean" >&2; return 1; }
    _in_list "$cqrs" "yes no" || { echo "--cqrs must be yes or no" >&2; return 1; }
    _in_list "$modulith" "yes no" || { echo "--modulith must be yes or no" >&2; return 1; }
    _in_list "$observability" "yes no" || { echo "--observability must be yes or no" >&2; return 1; }
    _in_list "$security" "yes no" || { echo "--security must be yes or no" >&2; return 1; }
    _in_list "$openapi" "yes no" || { echo "--openapi must be yes or no" >&2; return 1; }
    _in_list "$keycloak" "yes no" || { echo "--keycloak must be yes or no" >&2; return 1; }
    [[ "$keycloak" == no || "$security" == yes ]] ||
        { echo "Keycloak requires Spring Security (--security yes)" >&2; return 1; }

    if [[ "$db" == none ]]; then
        [[ "$access" == none ]] ||
            { echo "Data access '$access' needs a database (--db != none)" >&2; return 1; }
        [[ "$cqrs" == no ]] ||
            { echo "CQRS requires a database (--db != none)" >&2; return 1; }
    else
        _in_list "$access" "jpa jdbc" ||
            { echo "Database '$db' needs data access jpa or jdbc (got '$access')" >&2; return 1; }
    fi
}

# deps_for DB ACCESS MODULITH [OBSERVABILITY=no] [SECURITY=no] [OPENAPI=yes] [KEYCLOAK=no]
# → comma list for Initializr
# OpenAPI: springdoc-openapi (Swagger UI).
# Observability: Prometheus metrics, OpenTelemetry traces, and Docker Compose for the local Grafana stack
# (Initializr puts grafana/otel-lgtm in compose.yaml).
# Security: OAuth2 resource server (JWT). Keycloak adds Docker Compose for the local server
# (apply-assets.sh adds the service).
deps_for() {
    local db=$1 access=$2 modulith=$3 observability=${4:-no} security=${5:-no} openapi=${6:-yes}
    local keycloak=${7:-no} deps=$BASE_DEPS
    [[ "$openapi" == yes ]] && deps+=",springdoc-openapi"
    if [[ "$db" != none ]]; then
        deps+=",$db,data-$access,liquibase"
        is_embedded "$db" || deps+=",testcontainers"
        uses_compose "$db" && deps+=",docker-compose"
    fi
    [[ "$modulith" == yes ]] && deps+=",modulith"
    if [[ "$observability" == yes ]]; then
        deps+=",prometheus,opentelemetry"
        [[ ",$deps," == *",docker-compose,"* ]] || deps+=",docker-compose"
    fi
    if [[ "$security" == yes ]]; then
        deps+=",oauth2-resource-server"
        [[ "$keycloak" == yes && ",$deps," != *",docker-compose,"* ]] && deps+=",docker-compose"
    fi
    echo "$deps"
}

# latest_boot4 METADATA_JSON → the newest stable 4.x version (no SNAPSHOT/M/RC)
latest_boot4() {
    jq -r '[.bootVersion.values[].id
            | select(startswith("4.") and (test("SNAPSHOT|M[0-9]|RC") | not))][0] // empty' "$1"
}
