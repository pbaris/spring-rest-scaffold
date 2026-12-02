#!/usr/bin/env bash
# Οι επιλογές του scaffold και πώς μεταφράζονται σε dependencies του Spring Initializr.
# Αυτό το αρχείο γίνεται `source`· δεν έχει side effects.
#
# Για να προσθέσεις επιλογή: άλλαξε εδώ, στο tests/test_options.sh
# και στο references/options.md.

# Πάντα μέσα, σε κάθε project.
BASE_DEPS="web,actuator,validation,lombok,springdoc-openapi"

# Βάσεις που προσφέρουμε (ids του Initializr). Η sqlite μένει εκτός:
# δεν την υποστηρίζουν καλά Hibernate και Liquibase.
SUPPORTED_DBS="none postgresql mysql mariadb sqlserver oracle db2 h2 hsql derby"

# Embedded βάσεις: τρέχουν μέσα στη JVM, άρα δεν θέλουν Testcontainers/Docker.
EMBEDDED_DBS="h2 hsql derby"

_in_list() { # VALUE "LIST"
    [[ " $2 " == *" $1 "* ]]
}

is_embedded() { _in_list "$1" "$EMBEDDED_DBS"; }

# validate_options DB ACCESS ARCH CQRS MODULITH
# Επιστρέφει 0 αν ο συνδυασμός επιτρέπεται, αλλιώς τυπώνει τον λόγο στο stderr.
validate_options() {
    local db=$1 access=$2 arch=$3 cqrs=$4 modulith=$5
    _in_list "$db" "$SUPPORTED_DBS" ||
        { echo "Unsupported database '$db'. Allowed: $SUPPORTED_DBS" >&2; return 1; }
    _in_list "$arch" "layered clean" ||
        { echo "Unknown architecture '$arch'. Allowed: layered clean" >&2; return 1; }
    _in_list "$cqrs" "yes no" || { echo "--cqrs must be yes or no" >&2; return 1; }
    _in_list "$modulith" "yes no" || { echo "--modulith must be yes or no" >&2; return 1; }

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

# deps_for DB ACCESS MODULITH → comma list για το Initializr
deps_for() {
    local db=$1 access=$2 modulith=$3 deps=$BASE_DEPS
    if [[ "$db" != none ]]; then
        deps+=",$db,data-$access,liquibase"
        is_embedded "$db" || deps+=",testcontainers"
    fi
    [[ "$modulith" == yes ]] && deps+=",modulith"
    echo "$deps"
}

# latest_boot4 METADATA_JSON → η νεότερη σταθερή έκδοση 4.x (χωρίς SNAPSHOT/M/RC)
latest_boot4() {
    jq -r '[.bootVersion.values[].id
            | select(startswith("4.") and (test("SNAPSHOT|M[0-9]|RC") | not))][0] // empty' "$1"
}
