#!/usr/bin/env bash
# Puts the project rules in the root, so the IDE, the build (Maven or Gradle) and agents see them,
# and brings the Initializr code up to the standards (checkstyle).
#
# Usage:
#   apply-assets.sh --project DIR --db X --access Y --arch Z --cqrs yes|no --modulith yes|no
#                   [--observability yes|no] [--security yes|no] [--keycloak yes|no] [--openapi yes|no]
#                   [--openapi-ui swagger|scalar|both]
#                   [--error-handling yes|no]
#                   [--no-checkstyle] [--no-editorconfig] [--no-openwiki] [--no-ci]
#
# Safe to run again: whatever already exists with the same content stays as it is, whatever
# exists with different content is NOT replaced ("skip: <path> exists").
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
assets="$here/../assets"
source "$here/lib/template.sh"
source "$here/lib/error_handling.sh"
source "$here/lib/options.sh"

project="" db="" access="" arch="" cqrs="" modulith="" observability=no security=no keycloak=no openapi=yes openapi_ui=swagger
error_handling=yes
checkstyle=yes editorconfig=yes openwiki=yes ci=yes
die() { echo "error: $*" >&2; exit 1; }

while (( $# )); do
    case "$1" in
        --no-checkstyle) checkstyle=no; shift; continue ;;
        --no-editorconfig) editorconfig=no; shift; continue ;;
        --no-openwiki) openwiki=no; shift; continue ;;
        --no-ci) ci=no; shift; continue ;;
        --project) project=$2 ;; --db) db=$2 ;; --access) access=$2 ;;
        --arch) arch=$2 ;; --cqrs) cqrs=$2 ;; --modulith) modulith=$2 ;;
        --observability) observability=$2 ;; --security) security=$2 ;;
        --keycloak) keycloak=$2 ;; --openapi) openapi=$2 ;; --openapi-ui) openapi_ui=$2 ;;
        --error-handling) error_handling=$2 ;;
        *) die "unknown option: $1" ;;
    esac
    shift 2 || die "missing value for $1"
done
pom="$project/pom.xml" gradle="$project/build.gradle.kts"
if [[ -f "$pom" ]]; then build=maven
elif [[ -f "$gradle" ]]; then build=gradle
else die "--project must point to a Maven or Gradle (Kotlin DSL) project (no pom.xml or build.gradle.kts in '$project')"
fi
for v in db access arch cqrs modulith; do [[ -n "${!v}" ]] || die "--$v is required"; done
[[ $observability == yes || $observability == no ]] || die "--observability must be yes or no"
[[ $security == yes || $security == no ]] || die "--security must be yes or no"
[[ $keycloak == yes || $keycloak == no ]] || die "--keycloak must be yes or no"
[[ $openapi == yes || $openapi == no ]] || die "--openapi must be yes or no"
[[ $openapi_ui =~ ^(swagger|scalar|both)$ ]] || die "--openapi-ui must be swagger, scalar or both"
[[ $error_handling == yes || $error_handling == no ]] || die "--error-handling must be yes or no"
[[ $keycloak == no || $security == yes ]] || die "--keycloak yes requires --security yes"
# Template flags for the OpenAPI pages: swagger and/or scalar, the README row (ui-*), and the token hints.
ui_flags=("ui-$openapi_ui")
[[ $openapi_ui != scalar ]] && ui_flags+=(swagger)
[[ $openapi_ui != swagger ]] && ui_flags+=(scalar)
[[ $security == yes && $openapi_ui != scalar ]] && ui_flags+=(security-swagger)
[[ $security == yes && $openapi_ui != swagger ]] && ui_flags+=(security-scalar)

# --- The project's own values and build commands (Maven or Gradle) ---
pom_value() { # TAG → first <TAG> of the project itself (not of <parent>)
    awk -v tag="$1" '
        /<parent>/ { inparent = 1 } /<\/parent>/ { inparent = 0; next }
        !inparent && index($0, "<" tag ">") { sub(".*<" tag ">", ""); sub("</" tag ">.*", ""); print; exit }
    ' "$pom" | sed -e 's/&quot;/"/g' -e "s/&apos;/'/g" -e 's/&lt;/</g' -e 's/&gt;/>/g' -e 's/&amp;/\&/g'
}
kts_string() { # KEY → value of KEY = "value" in build.gradle.kts
    sed -n "s/^$1 = \"\(.*\)\"\$/\1/p" "$gradle" | head -n1
}
if [[ $build == maven ]]; then
    group=$(pom_value groupId) artifact=$(pom_value artifactId) name=$(pom_value name)
    # Inside <parent> is the Spring Boot version.
    boot=$(awk '/<parent>/,/<\/parent>/' "$pom" | sed -n 's:.*<version>\(.*\)</version>.*:\1:p' | head -n1)
    java=$(sed -n 's:.*<java.version>\(.*\)</java.version>.*:\1:p' "$pom" | head -n1)
    build_label="Maven (wrapper included)"
    cmd_verify="./mvnw verify" cmd_verify_ci="./mvnw -B verify" cmd_test="./mvnw test"
    cmd_run="./mvnw spring-boot:run" cmd_test_run="./mvnw spring-boot:test-run"
    cmd_run_local="./mvnw spring-boot:run -Dspring-boot.run.profiles=local"
    build_file=pom.xml java_where='`<java.version>` in `pom.xml`' ci_cache=maven
else
    group=$(kts_string group) name=$(kts_string description)
    artifact=$(sed -n 's/^rootProject.name = "\(.*\)"$/\1/p' "$project/settings.gradle.kts" | head -n1)
    boot=$(sed -n 's/.*id("org.springframework.boot") version "\(.*\)".*/\1/p' "$gradle" | head -n1)
    java=$(sed -n 's/.*JavaLanguageVersion.of(\([0-9]*\)).*/\1/p' "$gradle" | head -n1)
    build_label="Gradle (Kotlin DSL, wrapper included)"
    cmd_verify="./gradlew build" cmd_verify_ci="./gradlew build" cmd_test="./gradlew test"
    cmd_run="./gradlew bootRun" cmd_test_run="./gradlew bootTestRun"
    cmd_run_local="./gradlew bootRun --args='--spring.profiles.active=local'"
    build_file=build.gradle.kts java_where='the Java toolchain in `build.gradle.kts`' ci_cache=gradle
fi
name=${name:-$artifact}
# Placeholders shared by AGENTS.md, README.md and the CI workflow.
build_values=("build=$build_label" "verify=$cmd_verify" "verify_ci=$cmd_verify_ci" "test=$cmd_test" "run=$cmd_run"
    "test_run=$cmd_test_run" "run_local=$cmd_run_local" "build_file=$build_file" "java_where=$java_where"
    "ci_cache=$ci_cache")

# install_file SOURCE RELATIVE_DEST: copies only when the file is missing.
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

# --- 1. Rule files in the root ---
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

# OWASP review: a checklist for people, one project skill for every agent tool.
# OpenCode and Codex read .agents/skills/, Claude Code reads .claude/skills/ (a relative link).
install_file "$assets/security/owasp-checklist.md" docs/security/owasp-checklist.md
install_file "$assets/skills/owasp-review/SKILL.md" .agents/skills/owasp-review/SKILL.md
link="$project/.claude/skills/owasp-review"
if [[ ! -e "$link" && ! -L "$link" ]]; then
    mkdir -p "$project/.claude/skills"
    ln -s ../../.agents/skills/owasp-review "$link"
    echo "added: .claude/skills/owasp-review"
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

# --- 2. AGENTS.md from the template, with only the sections that apply ---
flags=("arch-$arch")
[[ $db != none ]] && flags+=(db)
[[ $cqrs == yes ]] && flags+=(cqrs)
[[ $modulith == yes ]] && flags+=(modulith)
[[ $checkstyle == yes ]] && flags+=(checkstyle)
[[ $openwiki == yes ]] && flags+=(openwiki)
[[ $observability == yes ]] && flags+=(observability)
[[ $security == yes ]] && flags+=(security)
[[ $keycloak == yes ]] && flags+=(keycloak)
[[ $security == yes && $keycloak == no ]] && flags+=(external-idp)
[[ $openapi == yes ]] && flags+=(openapi "${ui_flags[@]}")
[[ $error_handling == yes ]] && flags+=(error-handling) || flags+=(spring-problemdetails)
[[ $security == yes ]] && flags+=("security-$([[ $openapi == yes ]] && echo openapi || echo noopenapi)")
rendered=$(mktemp); agents=$(mktemp); trap 'rm -f "$rendered" "$agents"' EXIT
render_template "$assets/AGENTS.md.tmpl" "${flags[@]}" > "$rendered"
fill_placeholders "$rendered" "java=$java" "${build_values[@]}" > "$agents"
install_file "$agents" AGENTS.md

# --- 3. Checkstyle in the build (once) ---
if [[ $build == maven && $checkstyle == yes ]] && ! grep -q '<artifactId>maven-checkstyle-plugin</artifactId>' "$pom"; then
    awk -v snippet="$assets/pom/checkstyle-plugin.xml" '
        !done && /<\/plugins>/ { while ((getline line < snippet) > 0) print line; done = 1 }
        { print }
    ' "$pom" > "$pom.tmp" && mv "$pom.tmp" "$pom"
    grep -q 'maven-checkstyle-plugin' "$pom" || die "could not add checkstyle plugin (no </plugins> in pom.xml)"
    echo "added: maven-checkstyle-plugin to pom.xml"
fi
if [[ $build == gradle && $checkstyle == yes ]] && ! grep -q '^checkstyle {' "$gradle"; then
    # The checkstyle plugin goes first in plugins { }, its settings at the end of the file.
    awk '{ print } !done && /^plugins \{$/ { print "    checkstyle"; done = 1 }' "$gradle" > "$gradle.tmp" &&
        mv "$gradle.tmp" "$gradle"
    cat "$assets/gradle/checkstyle.gradle.kts" >> "$gradle"
    grep -q '^    checkstyle$' "$gradle" || die "could not add checkstyle plugin (no plugins { } in build.gradle.kts)"
    echo "added: checkstyle to build.gradle.kts"
fi

# --- 3b. error-handling-spring-boot-starter in the build (once) ---
# Not on start.spring.io, so it is added here. The version goes with the project's Spring Boot version, from
# the compatibility table in the starter's README; if the table cannot be read, a pinned version.
[[ $build == maven ]] && build_path=$pom || build_path=$gradle
if [[ $error_handling == yes ]] && ! grep -q 'error-handling-spring-boot-starter' "$build_path"; then
    eh_table=$(mktemp)
    eh_pick=""
    if curl -sSfL --max-time 20 "${ERROR_HANDLING_TABLE_URL:-$ERROR_HANDLING_TABLE_URL_DEFAULT}" -o "$eh_table" 2>/dev/null; then
        eh_pick=$(error_handling_version "$boot" "$eh_table")
    fi
    rm -f "$eh_table"
    ERROR_HANDLING_VERSION=${eh_pick%% *}
    case $eh_pick in
        *" exact") eh_note="listed for Spring Boot ${boot%.*}.x" ;;
        *" nearest")
            eh_note="Spring Boot ${boot%.*}.x is not in its table yet: the version for the nearest older one"
            echo "warning: error-handling-spring-boot-starter $ERROR_HANDLING_VERSION: $eh_note; $cmd_verify checks it" >&2 ;;
        *)
            ERROR_HANDLING_VERSION=$ERROR_HANDLING_FALLBACK_VERSION
            eh_note="pinned: the compatibility table could not be read or has no row for Spring Boot $boot"
            echo "warning: error-handling-spring-boot-starter $ERROR_HANDLING_VERSION: $eh_note" >&2 ;;
    esac
fi
if [[ $error_handling == yes && $build == maven ]] && ! grep -q '<artifactId>error-handling-spring-boot-starter</artifactId>' "$pom"; then
    # Right after the first <dependencies>: the project's own list (dependencyManagement comes later).
    awk -v version="$ERROR_HANDLING_VERSION" '
        { print }
        !done && /<dependencies>/ {
            print "\t\t<dependency>"
            print "\t\t\t<groupId>io.github.wimdeblauwe</groupId>"
            print "\t\t\t<artifactId>error-handling-spring-boot-starter</artifactId>"
            print "\t\t\t<version>" version "</version>"
            print "\t\t</dependency>"
            done = 1
        }
    ' "$pom" > "$pom.tmp" && mv "$pom.tmp" "$pom"
    grep -q 'error-handling-spring-boot-starter' "$pom" || die "could not add error-handling-spring-boot-starter to pom.xml"
    echo "added: error-handling-spring-boot-starter $ERROR_HANDLING_VERSION to pom.xml ($eh_note)"
fi
if [[ $error_handling == yes && $build == gradle ]] && ! grep -q 'error-handling-spring-boot-starter' "$gradle"; then
    awk -v dep="    implementation(\"io.github.wimdeblauwe:error-handling-spring-boot-starter:$ERROR_HANDLING_VERSION\")" '
        { print } !done && /^dependencies \{$/ { print dep; done = 1 }
    ' "$gradle" > "$gradle.tmp" && mv "$gradle.tmp" "$gradle"
    grep -q 'error-handling-spring-boot-starter' "$gradle" || die "could not add error-handling-spring-boot-starter to build.gradle.kts"
    echo "added: error-handling-spring-boot-starter $ERROR_HANDLING_VERSION to build.gradle.kts ($eh_note)"
fi

# --- 3c. OpenAPI pages: Initializr adds the Swagger UI starter; Scalar replaces it or joins it (once) ---
# Same group and version: springdoc-openapi-starter-webmvc-scalar.
swagger_starter=springdoc-openapi-starter-webmvc-ui scalar_starter=springdoc-openapi-starter-webmvc-scalar
if [[ $openapi == yes && $openapi_ui != swagger ]] && ! grep -q "$scalar_starter" "$build_path"; then
    grep -q "$swagger_starter" "$build_path" || die "no $swagger_starter in $(basename "$build_path") to add Scalar to"
    if [[ $build == maven ]]; then
        # Collect each <dependency> block; the springdoc one is printed again with the Scalar starter.
        awk -v ui="$swagger_starter" -v scalar="$scalar_starter" -v both="$([[ $openapi_ui == both ]] && echo 1)" '
            /<dependency>/ { block = ""; inside = 1 }
            inside { block = block $0 "\n"; if (/<\/dependency>/) { inside = 0; emit() } ; next }
            { print }
            function emit(   copy) {
                if (index(block, "<artifactId>" ui "</artifactId>")) {
                    copy = block; sub(ui, scalar, copy)
                    if (both) printf "%s", block
                    printf "%s", copy
                } else printf "%s", block
            }
        ' "$pom" > "$pom.tmp" && mv "$pom.tmp" "$pom"
    else
        awk -v ui="$swagger_starter" -v scalar="$scalar_starter" -v both="$([[ $openapi_ui == both ]] && echo 1)" '
            index($0, ":" ui ":") { copy = $0; sub(ui, scalar, copy); if (both) print; print copy; next }
            { print }
        ' "$gradle" > "$gradle.tmp" && mv "$gradle.tmp" "$gradle"
    fi
    grep -q "$scalar_starter" "$build_path" || die "could not add $scalar_starter to $(basename "$build_path")"
    echo "added: Scalar ($scalar_starter) to $(basename "$build_path")"
fi

# Portable tools only from here on (no grep -P, sed -i): it must run on macOS too.
tab=$(printf '\t')

# --- 4. Initializr code uses tabs; checkstyle wants 4 spaces ---
while IFS= read -r -d '' f; do
    if grep -q "$tab" "$f"; then
        expand -t 4 "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    fi
done < <(find "$project/src" -name '*.java' -print0; find "$project" -maxdepth 1 -name '*.gradle.kts' -print0)

# --- 5. Javadoc on the *Application class (MissingJavadocType) ---
while IFS= read -r -d '' app; do
    grep -q '^@SpringBootApplication' "$app" || continue
    if ! grep -q '^/\*\*' "$app"; then
        awk -v doc="/** Entry point of the $name application. */" '
            !done && /^@SpringBootApplication/ { print doc; done = 1 }
            { print }
        ' "$app" > "$app.tmp" && mv "$app.tmp" "$app"
    fi
done < <(find "$project/src/main/java" -name '*.java' -print0)

# --- 5b. README.md: the chosen options, for people (no AI tooling in it) ---
app=$(grep -rl '^@SpringBootApplication' "$project/src/main/java" | head -n1)
package=$(sed -n 's/^package \(.*\);/\1/p' "$app" | head -n1)

case $db in
    none) db_label=None ;; postgresql) db_label=PostgreSQL ;; mysql) db_label=MySQL ;; mariadb) db_label=MariaDB ;;
    sqlserver) db_label="SQL Server" ;; oracle) db_label=Oracle ;; db2) db_label=Db2 ;; h2) db_label=H2 ;;
    hsql) db_label=HSQLDB ;; derby) db_label="Apache Derby" ;; *) db_label=$db ;;
esac
case $access in jpa) access_label="Spring Data JPA" ;; jdbc) access_label="Spring Data JDBC" ;; *) access_label="—" ;; esac
[[ $arch == clean ]] && arch_label="Clean Architecture" || arch_label="Layered"
yes_no() { [[ $1 == yes ]] && echo Yes || echo No; }
[[ $db != none ]] && migrations="Liquibase (XML changelogs)" || migrations="—"

readme_flags=("arch-$arch")
if [[ $db == none ]]; then
    readme_flags+=(nodb)
else
    readme_flags+=(db "$access")
    is_embedded "$db" && readme_flags+=(embedded-db) || readme_flags+=(container-db)
    [[ $db == sqlserver || $db == db2 ]] && readme_flags+=(licensed-db)
    if uses_compose "$db"; then readme_flags+=(compose); elif ! is_embedded "$db"; then readme_flags+=(testcontainers-run); fi
fi
[[ $cqrs == yes ]] && readme_flags+=(cqrs)
[[ $modulith == yes ]] && readme_flags+=(modulith)
[[ $checkstyle == yes ]] && readme_flags+=(checkstyle)
[[ $editorconfig == yes ]] && readme_flags+=(editorconfig)
[[ $ci == yes ]] && readme_flags+=(ci)
[[ $observability == yes ]] && readme_flags+=(observability)
[[ $security == yes ]] && readme_flags+=(security)
[[ $keycloak == yes ]] && readme_flags+=(keycloak)
[[ $security == yes && $keycloak == no ]] && readme_flags+=(external-idp)
[[ $openapi == yes ]] && readme_flags+=(openapi "${ui_flags[@]}")
[[ $error_handling == yes ]] && readme_flags+=(error-handling) || readme_flags+=(spring-problemdetails)
[[ $security == yes ]] && readme_flags+=("security-$([[ $openapi == yes ]] && echo openapi || echo noopenapi)")

readme_tmpl=$(mktemp); readme=$(mktemp); workflow=$(mktemp)
trap 'rm -f "$rendered" "$readme_tmpl" "$readme" "$workflow"' EXIT
render_template "$assets/README.md.tmpl" "${readme_flags[@]}" > "$readme_tmpl"
fill_placeholders "$readme_tmpl" "name=$name" "boot=$boot" "java=$java" "group=$group" \
    "artifact=$artifact" "package=$package" "database=$db_label" "access=$access_label" \
    "migrations=$migrations" "architecture=$arch_label" "modulith=$(yes_no "$modulith")" \
    "cqrs=$(yes_no "$cqrs")" "${build_values[@]}" > "$readme"
install_file "$readme" README.md

# --- 5c. CI: GitHub Actions runs the build with the project's Java ---
if [[ $ci == yes ]]; then
    fill_placeholders "$assets/github/ci.yml.tmpl" "java=$java" "${build_values[@]}" > "$workflow"
    install_file "$workflow" .github/workflows/ci.yml
fi

# --- 6. REST API errors as ProblemDetail (RFC 9457) ---
props="$project/src/main/resources/application.properties"
if [[ $error_handling == yes ]]; then
    # Spring's own ProblemDetail handler stays off: it would answer validation errors before the starter,
    # without the field errors.
    if ! grep -q '^error.handling.use-problem-detail-format=' "$props" 2>/dev/null; then
        {
            printf '\n# API errors: error-handling-spring-boot-starter, as ProblemDetail (RFC 9457).\n'
            printf '# Client errors (4xx) are logged at DEBUG, server errors (5xx) at ERROR with the stack trace.\n'
            printf 'error.handling.use-problem-detail-format=true\n'
            printf 'error.handling.log-levels.4xx=DEBUG\n'
            printf 'error.handling.log-levels.5xx=ERROR\n'
            printf 'error.handling.full-stacktrace-http-statuses=5xx\n'
            printf '# The starter logs every error code it converts at INFO.\n'
            printf 'logging.level.io.github.wimdeblauwe.errorhandlingspringbootstarter.ProblemDetailFactory=WARN\n'
        } >> "$props"
        echo "added: error.handling properties"
    fi
elif ! grep -q '^spring.mvc.problemdetails.enabled=' "$props" 2>/dev/null; then
    printf '\n# API errors are returned as ProblemDetail (RFC 9457).\nspring.mvc.problemdetails.enabled=true\n' >> "$props"
    echo "added: spring.mvc.problemdetails.enabled=true"
fi
# Virtual threads for request handling (Java 21+): blocking calls no longer hold a platform thread.
if ! grep -q '^spring.threads.virtual.enabled=' "$props"; then
    printf '\n# Requests run on virtual threads.\nspring.threads.virtual.enabled=true\n' >> "$props"
    echo "added: spring.threads.virtual.enabled=true"
fi

# --- 6b. Container images: pinned instead of Initializr's :latest (compose.yaml and the tests) ---
pin_files=("$project/compose.yaml")
while IFS= read -r -d '' tc; do pin_files+=("$tc"); done < <(find "$project/src/test" -name '*.java' -print0 2>/dev/null)
pin_images "${pin_files[@]}"

# --- 7. Database: Liquibase changelog and ddl-auto=validate ---
if [[ $db != none ]]; then
    changelog="src/main/resources/db/changelog/db.changelog-master.xml"
    if [[ ! -e "$project/$changelog" ]]; then
        mkdir -p "$(dirname "$project/$changelog")"
        {
            echo '<?xml version="1.0" encoding="UTF-8"?>'
            echo '<!-- Every schema change = a new changeset file in changes/, included here. -->'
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
    # Spring Boot looks for db.changelog-master.yaml by default; point it to the XML.
    if ! grep -q '^spring.liquibase.change-log=' "$props" 2>/dev/null; then
        printf '\n# Liquibase changelogs are in XML.\nspring.liquibase.change-log=classpath:%s\n' \
            "db/changelog/db.changelog-master.xml" >> "$props"
        echo "added: spring.liquibase.change-log"
    fi
    # Spring Modulith stores published events in its own table.
    [[ $modulith == yes ]] && install_file "$assets/liquibase/000-modulith-event-publication.xml" \
        src/main/resources/db/changelog/changes/000-modulith-event-publication.xml

    # Initializr writes an empty TestcontainersConfiguration for Db2 (no container): add the Db2 container.
    while IFS= read -r -d '' tc; do
        [[ $db == db2 ]] && ! grep -q 'Db2Container' "$tc" || continue
        tc_package=$(sed -n 's/^package \(.*\);/\1/p' "$tc" | head -n1)
        fill_placeholders "$assets/testcontainers/Db2TestcontainersConfiguration.java.tmpl" "package=$tc_package" \
            > "$tc.tmp" && mv "$tc.tmp" "$tc"
        echo "changed: $(basename "$tc") (Db2 container)"
    done < <(find "$project/src/test" -name TestcontainersConfiguration.java -print0)
    # Initializr makes it package-private; tests in sub-packages (e.g. note/) must be able to @Import it.
    while IFS= read -r -d '' tc; do
        sed 's/^class TestcontainersConfiguration/public class TestcontainersConfiguration/' "$tc" > "$tc.tmp" && mv "$tc.tmp" "$tc"
    done < <(find "$project/src/test" -name TestcontainersConfiguration.java -print0)
    # SQL Server and Db2 images have a licence; Testcontainers starts them only when it is accepted.
    lic="src/test/resources/container-license-acceptance.txt"
    if [[ $db == sqlserver || $db == db2 ]] && [[ ! -e "$project/$lic" ]]; then
        images=$(find "$project/src/test" -name TestcontainersConfiguration.java -exec \
            sed -n 's/.*DockerImageName.parse("\([^"]*\)").*/\1/p' {} + | sort -u)
        if [[ -n "$images" ]]; then
            mkdir -p "$project/src/test/resources"
            printf '%s\n' "$images" > "$project/$lic"
            echo "added: $lic"
        fi
    fi
    props="$project/src/main/resources/application.properties"
    if [[ $access == jpa ]] && ! grep -q '^spring.jpa.hibernate.ddl-auto=' "$props" 2>/dev/null; then
        printf '\n# The schema is managed by Liquibase only.\nspring.jpa.hibernate.ddl-auto=validate\n' >> "$props"
        echo "added: spring.jpa.hibernate.ddl-auto=validate"
    fi
    # MySQL, Db2: Liquibase writes uuid as char(36), while Hibernate expects binary(16).
    # Tell Hibernate to use CHAR so they match (for our own entities too).
    if [[ $access == jpa && ($db == mysql || $db == db2) ]] &&
        ! grep -q '^spring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=' "$props"; then
        printf '\n# Liquibase stores UUIDs as char(36) on this database.\n%s\n' \
            'spring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=CHAR' >> "$props"
        echo "added: spring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=CHAR"
    fi
    # SQL Server: Liquibase writes "timestamp with time zone" as datetime2, while Hibernate expects
    # datetimeoffset for Instant. Store Instant as datetime2, always in UTC.
    if [[ $access == jpa && $db == sqlserver ]] &&
        ! grep -q '^spring.jpa.properties.hibernate.type.preferred_instant_jdbc_type=' "$props"; then
        printf '\n# Liquibase stores timestamps as datetime2 on SQL Server: Instant in UTC.\n%s\n%s\n' \
            'spring.jpa.properties.hibernate.type.preferred_instant_jdbc_type=TIMESTAMP' \
            'spring.jpa.properties.hibernate.jdbc.time_zone=UTC' >> "$props"
        echo "added: spring.jpa.properties.hibernate.type.preferred_instant_jdbc_type=TIMESTAMP"
    fi
fi

# --- 8. Observability: Prometheus metrics and OpenTelemetry traces ---
if [[ $observability == yes ]]; then
    props="$project/src/main/resources/application.properties"
    if ! grep -q '^management.endpoints.web.exposure.include=' "$props" 2>/dev/null; then
        printf '
# Metrics for Prometheus; every other actuator endpoint stays closed.
%s
' \
            'management.endpoints.web.exposure.include=health,prometheus' >> "$props"
        echo "added: management.endpoints.web.exposure.include"
    fi
    if ! grep -q '^management.tracing.sampling.probability=' "$props" 2>/dev/null; then
        printf '
# Trace every request locally; use a lower value in production (e.g. 0.1).
%s
' \
            'management.tracing.sampling.probability=1.0' >> "$props"
        echo "added: management.tracing.sampling.probability"
    fi
fi
# Initializr also starts the Grafana LGTM stack (a 3.8 GB image) in every test; Spring Boot exports no traces or
# metrics in tests, so it only slows them down. It stays in compose.yaml for local runs.
while IFS= read -r -d '' tc; do
    grep -q 'LgtmStackContainer' "$tc" || continue
    awk '
        /LgtmStackContainer;$/ && /^import / { next }
        inblock { block = block "\n" $0; if ($0 ~ /^(\t|    )}$/) { if (block !~ /Lgtm/) print block; inblock = 0 }; next }
        pending { pending = 0; if ($0 ~ /^[ \t]*@Bean$/) { inblock = 1; block = "\n" $0; next } print "" }
        /^$/ { pending = 1; next }
        { print }
        END { if (pending) print "" }
    ' "$tc" > "$tc.tmp" && mv "$tc.tmp" "$tc"
    echo "changed: $(basename "$tc") (no Grafana LGTM container in tests)"
done < <(find "$project/src/test" -name TestcontainersConfiguration.java -print0 2>/dev/null)

# --- 9. Spring Security: JWT resource server; Keycloak in compose.yaml for local runs (optional) ---
if [[ $security == yes ]]; then
    props="$project/src/main/resources/application.properties"
    if ! grep -q '^spring.security.oauth2.resourceserver.jwt.issuer-uri=' "$props" 2>/dev/null; then
        {
            if [[ $keycloak == yes ]]; then
                printf '\n# JWT bearer tokens. Local issuer: Keycloak from compose.yaml. In other environments set\n'
                printf '# SPRING_SECURITY_OAUTH2_RESOURCESERVER_JWT_ISSUER_URI (and _AUDIENCES).\n'
                printf 'spring.security.oauth2.resourceserver.jwt.issuer-uri=%s\n' "http://localhost:8180/realms/$artifact"
            else
                printf '\n# JWT bearer tokens from your identity provider: set OAUTH2_ISSUER_URI (the app does not\n'
                printf '# start without it). The audience can be changed with SPRING_SECURITY_OAUTH2_RESOURCESERVER_JWT_AUDIENCES.\n'
                printf 'spring.security.oauth2.resourceserver.jwt.issuer-uri=${OAUTH2_ISSUER_URI}\n'
            fi
            printf 'spring.security.oauth2.resourceserver.jwt.audiences=%s\n' "$artifact"
        } >> "$props"
        echo "added: spring.security.oauth2.resourceserver.jwt"
    fi
fi
# Without Keycloak, tests get a placeholder issuer: it is only contacted when a real token is checked.
# classpath:config/application.properties is read on top of application.properties, in tests only.
if [[ $security == yes && $keycloak == no ]]; then
    test_props="$project/src/test/resources/config/application.properties"
    if ! grep -q '^spring.security.oauth2.resourceserver.jwt.issuer-uri=' "$test_props" 2>/dev/null; then
        mkdir -p "$(dirname "$test_props")"
        {
            printf '# Tests only: a placeholder issuer, so the context starts without OAUTH2_ISSUER_URI.\n'
            printf 'spring.security.oauth2.resourceserver.jwt.issuer-uri=http://localhost:9999/realms/test\n'
        } >> "$test_props"
        echo "added: src/test/resources/config/application.properties (test issuer)"
    fi
fi
if [[ $keycloak == yes ]]; then
    realm=$(mktemp); trap 'rm -f "$rendered" "$readme_tmpl" "$readme" "$workflow" "$realm"' EXIT
    fill_placeholders "$assets/keycloak/realm.json.tmpl" "artifact=$artifact" > "$realm"
    install_file "$realm" "keycloak/$artifact-realm.json"
    compose="$project/compose.yaml"
    # Initializr writes "services: {}" when it knows no service to add (e.g. no database).
    if [[ ! -f "$compose" ]] || grep -qx 'services: {}' "$compose"; then printf 'services:\n' > "$compose"; fi
    if ! grep -q '^  keycloak:' "$compose"; then
        cat "$assets/keycloak/compose-service.yaml" >> "$compose"
        echo "added: keycloak service in compose.yaml"
    fi
fi

# --- 10. OpenAPI: OpenApiConfig with the API description from openapi-readme.md (Markdown) ---
# Spring configuration of the whole application: infrastructure/config/ (clean) or config/ (layered), in the
# root package (outside every module with Modulith).
[[ $arch == clean ]] && config_package="$package.infrastructure.config" || config_package="$package.config"
config_dir=${config_package//.//}
if [[ $openapi == yes ]]; then
    # The title is a Java string: escape backslashes and quotes.
    title=${name//\\/\\\\}; title=${title//\"/\\\"}
    oa_flags=(); [[ $security == yes ]] && oa_flags+=(security) || oa_flags+=(nosecurity)
    oa_rendered=$(mktemp); oa_config=$(mktemp); oa_tests=$(mktemp)
    trap 'rm -f "$rendered" "$readme_tmpl" "$readme" "$workflow" "${realm:-}" "$oa_rendered" "$oa_config" "$oa_tests"' EXIT
    render_template "$assets/openapi/OpenApiConfig.java.tmpl" "${oa_flags[@]}" > "$oa_rendered"
    fill_placeholders "$oa_rendered" "package=$config_package" "title=$title" > "$oa_config"
    install_file "$oa_config" "src/main/java/$config_dir/OpenApiConfig.java"
    fill_placeholders "$assets/openapi/OpenApiConfigTests.java.tmpl" "package=$config_package" > "$oa_tests"
    install_file "$oa_tests" "src/test/java/$config_dir/OpenApiConfigTests.java"
fi

# --- 11. Error handling: ErrorHandlingConfig hides 5xx details (and writes 401/403 as ProblemDetail) ---
if [[ $error_handling == yes ]]; then
    eh_flags=(); [[ $security == yes ]] && eh_flags+=(security) || eh_flags+=(nosecurity)
    eh_rendered=$(mktemp); eh_config=$(mktemp); eh_tests=$(mktemp)
    trap 'rm -f "$rendered" "$readme_tmpl" "$readme" "$workflow" "${realm:-}" "${oa_rendered:-}" "${oa_config:-}" \
        "${oa_tests:-}" "$eh_rendered" "$eh_config" "$eh_tests"' EXIT
    render_template "$assets/errorhandling/ErrorHandlingConfig.java.tmpl" "${eh_flags[@]}" > "$eh_rendered"
    fill_placeholders "$eh_rendered" "package=$config_package" > "$eh_config"
    install_file "$eh_config" "src/main/java/$config_dir/ErrorHandlingConfig.java"
    fill_placeholders "$assets/errorhandling/ErrorHandlingConfigTests.java.tmpl" "package=$config_package" > "$eh_tests"
    install_file "$eh_tests" "src/test/java/$config_dir/ErrorHandlingConfigTests.java"
    # 404 for unknown paths, 405, 406, 415 happen before a controller is found; the starter handles only
    # @RestController errors, so this advice gives them the same format.
    for f in NoHandlerErrorAdvice NoHandlerErrorAdviceTests; do
        fill_placeholders "$assets/errorhandling/$f.java.tmpl" "package=$config_package" > "$eh_tests"
        [[ $f == *Tests ]] && dest="src/test/java/$config_dir/$f.java" || dest="src/main/java/$config_dir/$f.java"
        install_file "$eh_tests" "$dest"
    done
fi
