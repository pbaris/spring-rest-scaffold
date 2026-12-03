#!/usr/bin/env bash
# Βάζει τους κανόνες του project στο root, ώστε να τους βλέπουν IDE, Maven και agents,
# και φέρνει τον κώδικα του Initializr στα standards (checkstyle).
#
# Χρήση:
#   apply-assets.sh --project DIR --db X --access Y --arch Z --cqrs yes|no --modulith yes|no
#                   [--no-checkstyle] [--no-editorconfig] [--no-openwiki]
#
# Ασφαλές να ξανατρέξει: ό,τι υπάρχει ήδη ίδιο μένει ως έχει, ό,τι υπάρχει
# με διαφορετικό περιεχόμενο ΔΕΝ αντικαθίσταται ("skip: <path> exists").
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
assets="$here/../assets"
source "$here/lib/template.sh"

project="" db="" access="" arch="" cqrs="" modulith=""
checkstyle=yes editorconfig=yes openwiki=yes
die() { echo "error: $*" >&2; exit 1; }

while (( $# )); do
    case "$1" in
        --no-checkstyle) checkstyle=no; shift; continue ;;
        --no-editorconfig) editorconfig=no; shift; continue ;;
        --no-openwiki) openwiki=no; shift; continue ;;
        --project) project=$2 ;; --db) db=$2 ;; --access) access=$2 ;;
        --arch) arch=$2 ;; --cqrs) cqrs=$2 ;; --modulith) modulith=$2 ;;
        *) die "unknown option: $1" ;;
    esac
    shift 2 || die "missing value for $1"
done
[[ -f "$project/pom.xml" ]] || die "--project must point to a Maven project (no pom.xml in '$project')"
for v in db access arch cqrs modulith; do [[ -n "${!v}" ]] || die "--$v is required"; done

# install_file SOURCE RELATIVE_DEST: αντιγράφει μόνο αν το αρχείο λείπει.
install_file() {
    local src=$1 dest="$project/$2"
    if [[ -e "$dest" ]]; then
        cmp -s "$src" "$dest" || echo "skip: $2 exists"
        return 0
    fi
    mkdir -p "$(dirname "$dest")"
    cp "$src" "$dest"
    echo "added: $2"
}

# --- 1. Αρχεία κανόνων στο root ---
install_file "$assets/lombok.config" lombok.config
install_file "$assets/CLAUDE.md" CLAUDE.md
install_file "$assets/vscode/extensions.json" .vscode/extensions.json
[[ $editorconfig == yes ]] && install_file "$assets/editorconfig" .editorconfig
if [[ $checkstyle == yes ]]; then
    install_file "$assets/checkstyle.xml" checkstyle.xml
    install_file "$assets/vscode/settings.json" .vscode/settings.json
fi
if [[ $openwiki == yes ]]; then
    install_file "$assets/openwiki/INSTRUCTIONS.md" openwiki/INSTRUCTIONS.md
    install_file "$assets/openwikiignore" .openwikiignore
fi

# .gitignore for team work. Initializr ignores the whole .vscode/ folder, which would also hide the
# shared settings; a folder ignored as a whole cannot be re-included, so it becomes .vscode/* here.
gitignore="$project/.gitignore"
if ! grep -q '^### spring-rest-scaffold' "$gitignore" 2>/dev/null; then
    if [[ -f "$gitignore" ]]; then
        sed 's:^\.vscode/$:.vscode/*:' "$gitignore" > "$gitignore.tmp" && mv "$gitignore.tmp" "$gitignore"
        echo >> "$gitignore"
    fi
    cat "$assets/gitignore" >> "$gitignore"
    echo "added: team entries to .gitignore"
fi

# --- 2. AGENTS.md από το template, μόνο με τις ενότητες που ισχύουν ---
flags=("arch-$arch")
[[ $db != none ]] && flags+=(db)
[[ $cqrs == yes ]] && flags+=(cqrs)
[[ $modulith == yes ]] && flags+=(modulith)
[[ $checkstyle == yes ]] && flags+=(checkstyle)
[[ $openwiki == yes ]] && flags+=(openwiki)
rendered=$(mktemp); trap 'rm -f "$rendered"' EXIT
render_template "$assets/AGENTS.md.tmpl" "${flags[@]}" > "$rendered"
install_file "$rendered" AGENTS.md

# --- 3. Checkstyle στο Maven build (μία φορά) ---
pom="$project/pom.xml"
if [[ $checkstyle == yes ]] && ! grep -q '<artifactId>maven-checkstyle-plugin</artifactId>' "$pom"; then
    awk -v snippet="$assets/pom/checkstyle-plugin.xml" '
        !done && /<\/plugins>/ { while ((getline line < snippet) > 0) print line; done = 1 }
        { print }
    ' "$pom" > "$pom.tmp" && mv "$pom.tmp" "$pom"
    grep -q 'maven-checkstyle-plugin' "$pom" || die "could not add checkstyle plugin (no </plugins> in pom.xml)"
    echo "added: maven-checkstyle-plugin to pom.xml"
fi

# Μόνο φορητά εργαλεία από εδώ και κάτω (χωρίς grep -P, sed -i): πρέπει να τρέχει και σε macOS.
tab=$(printf '\t')

# --- 4. Ο κώδικας του Initializr έχει tabs· το checkstyle θέλει 4 κενά ---
while IFS= read -r -d '' f; do
    if grep -q "$tab" "$f"; then
        expand -t 4 "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    fi
done < <(find "$project/src" -name '*.java' -print0)

# --- 5. Javadoc στην κλάση *Application (MissingJavadocType) ---
name=$(sed -n 's:.*<name>\(.*\)</name>.*:\1:p' "$pom" | head -n1)
name=${name:-$(basename "$project")}
while IFS= read -r -d '' app; do
    grep -q '^@SpringBootApplication' "$app" || continue
    if ! grep -q '^/\*\*' "$app"; then
        awk -v doc="/** Entry point of the $name application. */" '
            !done && /^@SpringBootApplication/ { print doc; done = 1 }
            { print }
        ' "$app" > "$app.tmp" && mv "$app.tmp" "$app"
    fi
done < <(find "$project/src/main/java" -name '*.java' -print0)

# --- 6. Σφάλματα του REST API ως ProblemDetail (RFC 9457) ---
props="$project/src/main/resources/application.properties"
if ! grep -q '^spring.mvc.problemdetails.enabled=' "$props" 2>/dev/null; then
    printf '\n# Τα σφάλματα του API επιστρέφονται ως ProblemDetail (RFC 9457).\nspring.mvc.problemdetails.enabled=true\n' >> "$props"
    echo "added: spring.mvc.problemdetails.enabled=true"
fi

# --- 7. Βάση δεδομένων: Liquibase changelog και ddl-auto=validate ---
if [[ $db != none ]]; then
    changelog="src/main/resources/db/changelog/db.changelog-master.xml"
    if [[ ! -e "$project/$changelog" ]]; then
        mkdir -p "$(dirname "$project/$changelog")"
        {
            echo '<?xml version="1.0" encoding="UTF-8"?>'
            echo '<!-- Κάθε αλλαγή σχήματος = νέο changeset αρχείο στο changes/, που προστίθεται εδώ με include. -->'
            echo '<databaseChangeLog xmlns="http://www.liquibase.org/xml/ns/dbchangelog"'
            echo '                   xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"'
            echo '                   xsi:schemaLocation="http://www.liquibase.org/xml/ns/dbchangelog'
            echo '                       http://www.liquibase.org/xml/ns/dbchangelog/dbchangelog-latest.xsd">'
            echo
            [[ $modulith == yes ]] &&
                echo '    <include file="changes/000-modulith-event-publication.xml" relativeToChangelogFile="true"/>'
            echo '</databaseChangeLog>'
        } > "$project/$changelog"
        echo "added: $changelog"
    fi
    # Το Spring Boot ψάχνει από προεπιλογή το db.changelog-master.yaml· δηλώνουμε το XML.
    if ! grep -q '^spring.liquibase.change-log=' "$props" 2>/dev/null; then
        printf '\n# Τα Liquibase changelogs είναι σε XML.\nspring.liquibase.change-log=classpath:%s\n' \
            "db/changelog/db.changelog-master.xml" >> "$props"
        echo "added: spring.liquibase.change-log"
    fi
    # Το Spring Modulith αποθηκεύει τα events σε δικό του πίνακα.
    [[ $modulith == yes ]] && install_file "$assets/liquibase/000-modulith-event-publication.xml" \
        src/main/resources/db/changelog/changes/000-modulith-event-publication.xml

    # Το Initializr το φτιάχνει package-private· tests σε υποπακέτα (π.χ. note/) πρέπει να μπορούν να το κάνουν @Import.
    while IFS= read -r -d '' tc; do
        sed 's/^class TestcontainersConfiguration/public class TestcontainersConfiguration/' "$tc" > "$tc.tmp" && mv "$tc.tmp" "$tc"
    done < <(find "$project/src/test" -name TestcontainersConfiguration.java -print0)
    props="$project/src/main/resources/application.properties"
    if [[ $access == jpa ]] && ! grep -q '^spring.jpa.hibernate.ddl-auto=' "$props" 2>/dev/null; then
        printf '\n# Το σχήμα το διαχειρίζεται μόνο το Liquibase.\nspring.jpa.hibernate.ddl-auto=validate\n' >> "$props"
        echo "added: spring.jpa.hibernate.ddl-auto=validate"
    fi
    # MySQL: το Liquibase γράφει το uuid ως char(36), ενώ το Hibernate περιμένει binary(16).
    # Λέμε στο Hibernate να χρησιμοποιεί CHAR, ώστε να ταιριάζουν (και για τα δικά μας entities).
    if [[ $access == jpa && $db == mysql ]] && ! grep -q '^spring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=' "$props"; then
        printf '\n# Το Liquibase αποθηκεύει τα UUID ως char(36) στη MySQL.\nspring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=CHAR\n' >> "$props"
        echo "added: spring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=CHAR"
    fi
fi
