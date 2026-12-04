#!/usr/bin/env bash
# requires: network
# Initializr + apply-assets → the project passes ./mvnw verify with the user's checkstyle.
source "$(dirname "$0")/lib.sh"
S="$SKILL_DIR/scripts"
A="$SKILL_DIR/assets"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# JDK 25: from JAVA25_HOME, otherwise from sdkman.
jdk=${JAVA25_HOME:-$(ls -d "$HOME"/.sdkman/candidates/java/25* 2>/dev/null | head -n1)}
[[ -x "$jdk/bin/java" ]] || { fail "JDK 25 not found: set JAVA25_HOME"; finish; }

opts=(--db none --access none --arch clean --cqrs no --modulith no)

# --- Scenario A: everything on ---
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
# Error handling (default on): error-handling-spring-boot-starter as ProblemDetail; Spring's own ProblemDetail
# handler stays off, because it would answer validation errors first, without the field errors.
assert_contains "$p/pom.xml" '<artifactId>error-handling-spring-boot-starter</artifactId>'
assert_contains "$p/src/main/resources/application.properties" '^error.handling.use-problem-detail-format=true$'
assert_contains "$p/src/main/resources/application.properties" '^error.handling.log-levels.4xx=DEBUG$'
assert_not_contains "$p/src/main/resources/application.properties" 'spring.mvc.problemdetails'
ehc="$p/src/main/java/com/acme/demo/infrastructure/config/ErrorHandlingConfig.java"
assert_file "$ehc"
assert_contains "$ehc" 'withoutServerErrorDetails'
assert_not_contains "$ehc" '\{\{|<!--|UnauthorizedEntryPoint'
assert_file "$p/src/test/java/com/acme/demo/infrastructure/config/ErrorHandlingConfigTests.java"
# 404 for unknown paths, 405, 406, 415: no controller, so the starter does not see them; this advice does.
assert_file "$p/src/main/java/com/acme/demo/infrastructure/config/NoHandlerErrorAdvice.java"
assert_file "$p/src/test/java/com/acme/demo/infrastructure/config/NoHandlerErrorAdviceTests.java"
assert_contains "$p/src/main/resources/application.properties" \
    '^logging.level.io.github.wimdeblauwe.errorhandlingspringbootstarter.ProblemDetailFactory=WARN$'
assert_contains "$p/AGENTS.md" '^## Errors$'
assert_contains "$p/README.md" 'error-handling-spring-boot-starter'
assert_contains "$p/src/main/resources/application.properties" '^spring.threads.virtual.enabled=true$'
# OpenAPI (default on): OpenApiConfig loads src/main/resources/openapi-readme.md (Markdown) when it exists.
oac="$p/src/main/java/com/acme/demo/infrastructure/config/OpenApiConfig.java"
assert_file "$oac"
assert_contains "$oac" '^package com\.acme\.demo\.infrastructure\.config;$'
assert_contains "$oac" '"openapi-readme\.md"'
assert_contains "$oac" '"demo"'
assert_not_contains "$oac" '\{\{|SecurityScheme'
assert_no_file "$p/src/main/resources/openapi-readme.md"
assert_file "$p/src/test/java/com/acme/demo/infrastructure/config/OpenApiConfigTests.java"
assert_contains "$p/AGENTS.md" '^## API documentation$'
assert_contains "$p/AGENTS.md" 'openapi-readme\.md'
assert_contains "$p/README.md" 'openapi-readme\.md'
assert_contains "$p/.vscode/settings.json" 'java.checkstyle.configuration'
assert_contains "$p/.vscode/extensions.json" 'editorconfig.editorconfig'
assert_file "$p/openwiki/INSTRUCTIONS.md"
assert_file "$p/.openwikiignore"

# CI: GitHub Actions runs the same verify on every push and pull request, with the project's Java.
W="$p/.github/workflows/ci.yml"
assert_file "$W"
assert_not_contains "$W" '\{\{[a-z_]+\}\}'
assert_contains "$W" "java-version: '25'"
assert_contains "$W" './mvnw -B verify'
assert_contains "$W" '^  pull_request:'
assert_contains "$W" 'contents: read'
assert_contains "$p/README.md" '^## Continuous integration$'

# OWASP review: checklist for people and agents, one project skill shared by every tool.
assert_file "$p/docs/security/owasp-checklist.md"
assert_file "$p/.agents/skills/owasp-review/SKILL.md"
[[ -L "$p/.claude/skills/owasp-review" ]] || fail "no .claude/skills/owasp-review symlink"
assert_eq "../../.agents/skills/owasp-review" "$(readlink "$p/.claude/skills/owasp-review")" "relative skill link"
assert_file "$p/.claude/skills/owasp-review/SKILL.md"
assert_contains "$p/AGENTS.md" '^## Security review$'
assert_contains "$p/README.md" 'docs/security/owasp-checklist\.md'

# README.md describes the chosen options, with no AI tooling in it.
rd="$p/README.md"
assert_contains "$rd" '^# demo$'
assert_contains "$rd" '^\| Spring Boot \| 4\.[0-9]+\.[0-9]+ \|$'
assert_contains "$rd" '^\| Java \| 25 \|$'
assert_contains "$rd" '^\| Database \| None \|$'
assert_contains "$rd" '^\| Architecture \| Clean Architecture \|$'
assert_contains "$rd" '^\| CQRS \| No \|$'
assert_contains "$rd" '^\| Spring Modulith \| No \|$'
assert_contains "$rd" 'com\.acme\.demo'
assert_contains "$rd" 'swagger-ui\.html'
# OpenAPI UI (default Swagger UI): only the Swagger UI starter.
assert_contains "$p/pom.xml" '<artifactId>springdoc-openapi-starter-webmvc-ui</artifactId>'
assert_not_contains "$p/pom.xml" 'springdoc-openapi-starter-webmvc-scalar'
assert_not_contains "$rd" '[Ss]calar'
assert_contains "$rd" 'CheckStyle-IDEA'
assert_not_contains "$rd" '\{\{|Liquibase|Docker|[Oo]pen[Ww]iki|AGENTS\.md|CLAUDE\.md|[Aa]gent'
[[ -z "$(grep -rl "$(printf '\t')" "$p/src" --include='*.java')" ]] || fail "tabs left in java sources"

(cd "$p" && JAVA_HOME="$jdk" ./mvnw -q -B verify > "$T/a.log" 2>&1) ||
    { fail "mvnw verify failed"; tail -40 "$T/a.log"; }

# --- Scenario B: a second run changes nothing ---
bash "$S/apply-assets.sh" --project "$p" "${opts[@]}" >/dev/null || fail "second run failed"
assert_eq 1 "$(grep -c '<artifactId>maven-checkstyle-plugin</artifactId>' "$p/pom.xml")" "checkstyle plugin once"
app=$(find "$p/src/main/java" -name '*Application.java')
assert_eq 1 "$(grep -c 'Entry point of the' "$app")" "javadoc once"
assert_eq 1 "$(grep -c '^error.handling.use-problem-detail-format' "$p/src/main/resources/application.properties")" \
    "error handling properties once"
assert_eq 1 "$(grep -c '<artifactId>error-handling-spring-boot-starter</artifactId>' "$p/pom.xml")" "error handling dependency once"
assert_eq 1 "$(grep -c '^spring.threads.virtual.enabled' "$p/src/main/resources/application.properties")" "virtual threads once"
assert_eq 1 "$(grep -c '^### spring-rest-scaffold' "$p/.gitignore")" "gitignore block once"

# --- .gitignore for a team: share the rules and docs, keep personal and generated files out ---
git -C "$p" init -q
for f in .vscode/settings.json .vscode/extensions.json AGENTS.md CLAUDE.md checkstyle.xml .editorconfig \
    lombok.config .openwikiignore openwiki/INSTRUCTIONS.md openwiki/overview.md openwiki/.claims/a.json \
    openwiki/.page-manifest.json openwiki/.last-update.json .claude/settings.json .claude/skills/x/SKILL.md \
    .agents/skills/x/SKILL.md .env.example src/main/resources/application.properties; do
    git -C "$p" -c core.excludesFile=/dev/null check-ignore -q "$f" && fail "shared file is ignored: $f"
done
for f in target/classes/a.class HELP.md .idea/workspace.xml .vscode/launch.json .claude/settings.local.json \
    CLAUDE.local.md .superpowers/sdd/x.md openwiki/.run.json .env .env.local \
    src/main/resources/application-local.properties logs/app.log app.log .DS_Store Thumbs.db; do
    git -C "$p" -c core.excludesFile=/dev/null check-ignore -q "$f" || fail "local file is not ignored: $f"
done

# --- Scenario C: without checkstyle, openwiki and CI ---
q="$T/c"
# A name with quotes and '&': Maven keeps it XML-escaped in pom.xml; README and OpenApiConfig get it as typed.
bash "$S/initializr.sh" --out "$q" --group com.acme --artifact demo --name 'Demo "Notes" & Co' >/dev/null ||
    fail "initializr failed (c)"
bash "$S/apply-assets.sh" --project "$q" "${opts[@]}" --openapi-ui other >/dev/null 2>&1 &&
    fail "apply-assets accepted --openapi-ui other"
bash "$S/apply-assets.sh" --project "$q" "${opts[@]}" --no-checkstyle --no-openwiki --no-ci --error-handling no \
    --openapi-ui scalar >/dev/null || fail "apply-assets failed (c)"
# Scalar only: its starter replaces the Swagger UI one, in the same version.
assert_contains "$q/pom.xml" '<artifactId>springdoc-openapi-starter-webmvc-scalar</artifactId>'
assert_not_contains "$q/pom.xml" 'springdoc-openapi-starter-webmvc-ui'
assert_contains "$q/README.md" 'localhost:8080/scalar'
assert_not_contains "$q/README.md" '[Ss]wagger'
assert_contains "$q/AGENTS.md" '`/scalar`'
# Without the error handling starter: Spring's own ProblemDetail responses.
assert_contains "$q/src/main/resources/application.properties" '^spring.mvc.problemdetails.enabled=true$'
assert_not_contains "$q/src/main/resources/application.properties" 'error.handling'
assert_not_contains "$q/pom.xml" 'error-handling-spring-boot-starter'
[[ -z "$(find "$q/src" -name 'ErrorHandlingConfig*.java' -o -name 'NoHandlerErrorAdvice*.java')" ]] ||
    fail "error handling classes without error handling"
assert_not_contains "$q/AGENTS.md" '^## Errors$'
assert_no_file "$q/checkstyle.xml"
assert_no_file "$q/openwiki/INSTRUCTIONS.md"
assert_no_file "$q/.openwikiignore"
assert_no_file "$q/.github/workflows/ci.yml"
assert_not_contains "$q/README.md" 'Continuous integration'
assert_not_contains "$q/pom.xml" 'maven-checkstyle-plugin'
assert_file "$q/.editorconfig"
assert_file "$q/lombok.config"
assert_contains "$q/README.md" '^# Demo "Notes" & Co$'
assert_contains "$q/src/main/java/com/acme/demo/infrastructure/config/OpenApiConfig.java" \
    'TITLE = "Demo \\"Notes\\" & Co";'

# --- Scenario D: JPA database and CQRS → changelog, ddl-auto and the CQRS rules ---
r="$T/d"
bash "$S/initializr.sh" --out "$r" --group com.acme --artifact demo --db h2 --access jpa >/dev/null || fail "initializr failed (d)"
# The starter version comes from its compatibility table: here a copy with a row for this project's Boot minor.
r_boot=$(sed -n '/<parent>/,/<\/parent>/s:.*<version>\([0-9]*\.[0-9]*\)\..*</version>.*:\1:p' "$r/pom.xml")
awk -v minor="$r_boot" '{ print }
    /^\|error-handling-spring-boot-starter \|Spring Boot/ {
        print ""; print "|https://github.com/wimdeblauwe/error-handling-spring-boot-starter/releases/tag/9.9.9[9.9.9]"
        print "|" minor ".x"
    }' "$REPO_ROOT/tests/fixtures/error-handling-readme.adoc" > "$T/eh-table.adoc"
ERROR_HANDLING_TABLE_URL="$(file_url "$T/eh-table.adoc")" bash "$S/apply-assets.sh" --project "$r" --db h2 --access jpa \
    --arch clean --cqrs yes --modulith no > "$T/d.out" || fail "apply-assets failed (d)"
# CQRS on: AGENTS.md keeps the command/query rules for later work; off (scenario A): no CQRS section.
assert_contains "$r/AGENTS.md" '^### CQRS$'
assert_contains "$r/AGENTS.md" 'application/<feature>/command/'
assert_contains "$r/AGENTS.md" 'application/<feature>/query/'
assert_contains "$r/AGENTS.md" 'No mediator'
assert_contains "$r/README.md" '^\| CQRS \| Yes \|$'
assert_not_contains "$p/AGENTS.md" 'CQRS|command/|query/'
assert_contains "$r/pom.xml" '^			<version>9\.9\.9</version>$'
assert_contains "$T/d.out" 'error-handling-spring-boot-starter 9\.9\.9'
assert_file "$r/src/main/resources/db/changelog/db.changelog-master.xml"
assert_no_file "$r/src/main/resources/db/changelog/db.changelog-master.yaml"
assert_contains "$r/src/main/resources/db/changelog/db.changelog-master.xml" '<databaseChangeLog'
# Boot looks for the .yaml by default, so the XML master is set explicitly.
assert_contains "$r/src/main/resources/application.properties" \
    '^spring.liquibase.change-log=classpath:db/changelog/db.changelog-master.xml$'
assert_contains "$r/src/main/resources/application.properties" '^spring.jpa.hibernate.ddl-auto=validate$'
assert_no_file "$r/src/main/resources/application.yaml"

# --- Scenario E: PostgreSQL + Modulith → event_publication table and public TestcontainersConfiguration ---
# (found end-to-end: without them ddl-auto=validate fails and tests in sub-packages do not compile)
m="$T/e"
bash "$S/initializr.sh" --out "$m" --group com.acme --artifact demo --db postgresql --access jpa --modulith yes >/dev/null ||
    fail "initializr failed (e)"
# The table cannot be read: the pinned fallback version, with a warning.
ERROR_HANDLING_TABLE_URL="$(file_url "$T/no-such-table.adoc")" \
bash "$S/apply-assets.sh" --project "$m" --db postgresql --access jpa --arch clean --cqrs no --modulith yes \
    >/dev/null 2> "$T/e.err" ||
    fail "apply-assets failed (e)"
assert_contains "$T/e.err" '^warning: .*compatibility table'
fallback=$(sed -n 's/^ERROR_HANDLING_FALLBACK_VERSION="\(.*\)"$/\1/p' "$SKILL_DIR/scripts/lib/error_handling.sh")
assert_contains "$m/pom.xml" "^			<version>${fallback//./\\.}</version>$"
cl="$m/src/main/resources/db/changelog"
assert_file "$cl/changes/000-modulith-event-publication.xml"
assert_contains "$cl/changes/000-modulith-event-publication.xml" 'tableName="event_publication"'
assert_contains "$cl/db.changelog-master.xml" '<include file="changes/000-modulith-event-publication.xml" relativeToChangelogFile="true"/>'
[[ -z "$(find "$cl" -name '*.yaml')" ]] || fail "yaml changelogs left in $cl"
rd="$m/README.md"
assert_contains "$rd" 'compose\.yaml'
assert_contains "$rd" '^\| Database \| PostgreSQL \|$'
assert_contains "$rd" '^\| Data access \| Spring Data JPA \|$'
assert_contains "$rd" '^\| Spring Modulith \| Yes \|$'
assert_contains "$rd" 'db\.changelog-master\.xml'
assert_not_contains "$rd" 'spring-boot:test-run'   # PostgreSQL runs with Docker Compose
assert_contains "$rd" 'Docker'
assert_contains "$rd" 'ModularityTests'
assert_not_contains "$rd" '\{\{|[Oo]pen[Ww]iki|[Aa]gent'
tc=$(find "$m/src/test" -name TestcontainersConfiguration.java)
assert_contains "$tc" '^public class TestcontainersConfiguration'
# Without Modulith there is no such table.
assert_no_file "$r/src/main/resources/db/changelog/changes/000-modulith-event-publication.xml"

# --- Scenario F: MySQL + JPA + Modulith → UUID as CHAR, to match Liquibase's uuid (char(36)) ---
# (found in the final review: otherwise ddl-auto=validate expects binary(16) and the app does not start)
y="$T/f"
bash "$S/initializr.sh" --out "$y" --group com.acme --artifact demo --db mysql --access jpa --modulith yes >/dev/null ||
    fail "initializr failed (f)"
bash "$S/apply-assets.sh" --project "$y" --db mysql --access jpa --arch clean --cqrs no --modulith yes >/dev/null ||
    fail "apply-assets failed (f)"
assert_contains "$y/src/main/resources/application.properties" '^spring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=CHAR$'
assert_not_contains "$m/src/main/resources/application.properties" 'preferred_uuid_jdbc_type'   # postgresql: native uuid
if linux_docker; then
    (cd "$y" && JAVA_HOME="$jdk" ./mvnw -q -B verify > "$T/f.log" 2>&1) ||
        { fail "mysql+jpa+modulith verify failed"; grep -E 'Schema validation|ERROR\]' "$T/f.log" | head -5; }
else
    echo "note: no Linux Docker engine, skipped mysql verify"
fi

# --- Scenario G: PostgreSQL + observability → metrics endpoint, Grafana stack only in compose.yaml ---
# Initializr also puts the Grafana LGTM container (3.8 GB) in TestcontainersConfiguration; every test run would
# start it, though Spring Boot exports no traces or metrics in tests. It stays in compose.yaml for local runs.
g="$T/g"
bash "$S/initializr.sh" --out "$g" --group com.acme --artifact demo --db postgresql --access jpa \
    --observability yes >/dev/null || fail "initializr failed (g)"
bash "$S/apply-assets.sh" --project "$g" --db postgresql --access jpa --arch clean --cqrs no --modulith no \
    --observability yes >/dev/null || fail "apply-assets failed (g)"
gp="$g/src/main/resources/application.properties"
assert_contains "$gp" '^management.endpoints.web.exposure.include=health,prometheus$'
assert_contains "$gp" '^management.tracing.sampling.probability=1.0$'
assert_contains "$g/compose.yaml" "grafana/otel-lgtm:[0-9]+\.[0-9]+\.[0-9]+'"
# Images are pinned (Initializr writes :latest), in compose.yaml and in the tests.
assert_contains "$g/compose.yaml" "image: 'postgres:[0-9]+'"
assert_not_contains "$g/compose.yaml" ':latest'
gtc=$(find "$g/src/test" -name TestcontainersConfiguration.java)
assert_not_contains "$gtc" '[Ll]gtm'
assert_contains "$gtc" 'PostgreSQLContainer'
assert_contains "$gtc" 'parse\("postgres:[0-9]+"\)'
assert_contains "$g/README.md" '^## Observability$'
assert_contains "$g/README.md" '/actuator/prometheus'
assert_contains "$g/AGENTS.md" '^## Observability$'
assert_not_contains "$p/README.md" '^## Observability$'
assert_not_contains "$p/src/main/resources/application.properties" 'prometheus'
if linux_docker; then
    (cd "$g" && JAVA_HOME="$jdk" ./mvnw -q -B verify > "$T/g.log" 2>&1) ||
        { fail "postgres+observability verify failed"; grep -E 'ERROR\]' "$T/g.log" | head -5; }
else
    echo "note: no Linux Docker engine, skipped observability verify"
fi

# --- Scenario H: no database + Spring Security + Keycloak, layered → resource server, Keycloak in compose.yaml ---
h="$T/h"
bash "$S/initializr.sh" --out "$h" --group com.acme --artifact demo --arch layered --security yes --keycloak yes \
    >/dev/null || fail "initializr failed (h)"
bash "$S/apply-assets.sh" --project "$h" --db none --access none --arch layered --cqrs no --modulith no \
    --security yes --keycloak yes --openapi-ui both >/dev/null || fail "apply-assets failed (h)"
# Swagger UI and Scalar: both starters; both pages are public.
assert_contains "$h/pom.xml" '<artifactId>springdoc-openapi-starter-webmvc-ui</artifactId>'
assert_contains "$h/pom.xml" '<artifactId>springdoc-openapi-starter-webmvc-scalar</artifactId>'
assert_contains "$h/AGENTS.md" '`/swagger-ui\.html`'
assert_contains "$h/AGENTS.md" '`/scalar`'
assert_contains "$h/README.md" 'In Scalar'
assert_contains "$h/README.md" 'In Swagger UI'
# Layered: OpenApiConfig in config/, with the bearer scheme for the Authorize button in Swagger UI.
hoac="$h/src/main/java/com/acme/demo/config/OpenApiConfig.java"
assert_file "$hoac"
assert_contains "$hoac" 'addSecuritySchemes\(BEARER'
# With Spring Security, 401 and 403 come from the error handling starter too.
assert_contains "$h/src/main/java/com/acme/demo/config/ErrorHandlingConfig.java" 'UnauthorizedEntryPoint unauthorizedEntryPoint'
assert_contains "$h/src/main/java/com/acme/demo/config/ErrorHandlingConfig.java" 'ApiErrorResponseAccessDeniedHandler accessDeniedHandler'
assert_file "$h/src/test/java/com/acme/demo/config/OpenApiConfigTests.java"
assert_contains "$h/pom.xml" 'spring-boot-starter-security-oauth2-resource-server'
hp="$h/src/main/resources/application.properties"
assert_contains "$hp" '^spring.security.oauth2.resourceserver.jwt.issuer-uri=http://localhost:8180/realms/demo$'
assert_contains "$hp" '^spring.security.oauth2.resourceserver.jwt.audiences=demo$'
assert_contains "$h/compose.yaml" '^services:'
assert_contains "$h/compose.yaml" "quay.io/keycloak/keycloak:[0-9]+\.[0-9]+\.[0-9]+'"
assert_contains "$h/compose.yaml" "'8180:8080'"
realm="$h/keycloak/demo-realm.json"
assert_file "$realm"
jq -e '.realm == "demo" and (.users | length) == 1 and (.clients[0].directAccessGrantsEnabled)' "$realm" >/dev/null ||
    fail "realm file is not the expected JSON"
jq -e '[.clients[0].protocolMappers[].config."included.custom.audience"] | index("demo")' "$realm" >/dev/null ||
    fail "no audience mapper for demo"
assert_contains "$h/README.md" '^### Authentication$'
assert_contains "$h/AGENTS.md" '^## Authentication$'
assert_not_contains "$p/README.md" 'Authentication'
assert_not_contains "$p/src/main/resources/application.properties" 'oauth2'
# A second run adds nothing twice.
bash "$S/apply-assets.sh" --project "$h" --db none --access none --arch layered --cqrs no --modulith no \
    --security yes --keycloak yes --openapi-ui both >/dev/null || fail "second run failed (h)"
assert_eq 1 "$(grep -c '<artifactId>springdoc-openapi-starter-webmvc-scalar</artifactId>' "$h/pom.xml")" "scalar once"
assert_eq 1 "$(grep -c '^  keycloak:$' "$h/compose.yaml")" "keycloak service once"
assert_eq 1 "$(grep -c '^spring.security.oauth2.resourceserver.jwt.issuer-uri=' "$hp")" "issuer-uri once"
# The context starts without Keycloak: the issuer is only contacted for the first real token.
(cd "$h" && JAVA_HOME="$jdk" ./mvnw -q -B verify > "$T/h.log" 2>&1) ||
    { fail "security verify failed"; grep -E 'ERROR\]|Caused by' "$T/h.log" | head -5; }

# --- Scenario K: Spring Security without Keycloak, without OpenAPI → issuer from OAUTH2_ISSUER_URI ---
k="$T/k"
bash "$S/initializr.sh" --out "$k" --group com.acme --artifact demo --security yes --openapi no >/dev/null ||
    fail "initializr failed (k)"
assert_fails bash "$S/apply-assets.sh" --project "$k" --db none --access none --arch clean --cqrs no --modulith no \
    --keycloak yes
bash "$S/apply-assets.sh" --project "$k" --db none --access none --arch clean --cqrs no --modulith no \
    --security yes --openapi no --keycloak no >/dev/null || fail "apply-assets failed (k)"
assert_not_contains "$k/pom.xml" 'springdoc'
[[ -z "$(find "$k/src" -name OpenApiConfig.java)" ]] || fail "OpenApiConfig without OpenAPI"
kp="$k/src/main/resources/application.properties"
assert_contains "$kp" '^spring.security.oauth2.resourceserver.jwt.issuer-uri=\$\{OAUTH2_ISSUER_URI\}$'
assert_contains "$kp" '^spring.security.oauth2.resourceserver.jwt.audiences=demo$'
assert_no_file "$k/compose.yaml"
assert_no_file "$k/keycloak/demo-realm.json"
# Tests get a placeholder issuer; it is only contacted for a real token.
assert_contains "$k/src/test/resources/config/application.properties" \
    '^spring.security.oauth2.resourceserver.jwt.issuer-uri=http://localhost'
assert_contains "$k/README.md" 'OAUTH2_ISSUER_URI'
assert_not_contains "$k/README.md" '[Kk]eycloak|[Ss]wagger|openapi'
assert_not_contains "$k/AGENTS.md" '[Kk]eycloak|[Ss]wagger|## API documentation'
assert_contains "$k/AGENTS.md" '^## Authentication$'
(cd "$k" && JAVA_HOME="$jdk" ./mvnw -q -B verify > "$T/k.log" 2>&1) ||
    { fail "security without keycloak verify failed"; grep -E 'ERROR\]|Caused by' "$T/k.log" | head -5; }

# --- Scenario J: SQL Server and Db2 → container licence accepted; Db2 gets its container ---
# (found end-to-end: Testcontainers refuses both images without container-license-acceptance.txt,
# and Initializr writes an empty TestcontainersConfiguration for Db2, so tests had no database)
for jdb in sqlserver db2; do
    jd="$T/j-$jdb"
    bash "$S/initializr.sh" --out "$jd" --group com.acme --artifact demo --db "$jdb" --access jpa >/dev/null ||
        fail "initializr failed (j $jdb)"
    bash "$S/apply-assets.sh" --project "$jd" --db "$jdb" --access jpa --arch clean --cqrs no --modulith no >/dev/null ||
        fail "apply-assets failed (j $jdb)"
    lic="$jd/src/test/resources/container-license-acceptance.txt"
    assert_file "$lic"
    jtc=$(find "$jd/src/test" -name TestcontainersConfiguration.java)
    img=$(sed -n 's/.*DockerImageName.parse("\([^"]*\)").*/\1/p' "$jtc")
    [[ -n "$img" ]] || fail "no container image in $jtc"
    assert_eq "$img" "$(cat "$lic")" "licence file lists the container image ($jdb)"
    assert_not_contains "$lic" ':latest$'
    assert_contains "$jd/README.md" 'container-license-acceptance\.txt'
done
# Liquibase and Hibernate disagree on types: UUID on Db2 (char(36)), Instant on SQL Server (datetime2).
assert_contains "$T/j-db2/src/main/resources/application.properties" '^spring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=CHAR$'
jsp="$T/j-sqlserver/src/main/resources/application.properties"
assert_contains "$jsp" '^spring.jpa.properties.hibernate.type.preferred_instant_jdbc_type=TIMESTAMP$'
assert_contains "$jsp" '^spring.jpa.properties.hibernate.jdbc.time_zone=UTC$'
assert_not_contains "$jsp" 'preferred_uuid_jdbc_type'
jtc=$(find "$T/j-db2/src/test" -name TestcontainersConfiguration.java)
assert_contains "$jtc" 'Db2Container'
assert_contains "$jtc" '@ServiceConnection'
assert_contains "$jtc" 'icr\.io/db2_community/db2:[0-9]'
assert_contains "$jtc" '^public class TestcontainersConfiguration'
assert_no_file "$p/src/test/resources/container-license-acceptance.txt"

# --- Scenario I: Gradle (Kotlin DSL) + PostgreSQL + JPA → same rules, Gradle commands everywhere ---
k="$T/i"
bash "$S/initializr.sh" --out "$k" --group com.acme --artifact demo --name 'Demo Service' --build gradle \
    --db postgresql --access jpa >/dev/null || fail "initializr failed (i)"
bash "$S/apply-assets.sh" --project "$k" --db postgresql --access jpa --arch clean --cqrs no --modulith no \
    --openapi-ui scalar >/dev/null || fail "apply-assets failed (i)"
kb="$k/build.gradle.kts"
assert_contains "$kb" 'org\.springdoc:springdoc-openapi-starter-webmvc-scalar'
assert_not_contains "$kb" 'springdoc-openapi-starter-webmvc-ui'
assert_contains "$kb" '^    checkstyle$'
assert_contains "$kb" 'configFile = file\("checkstyle.xml"\)'
assert_contains "$kb" 'maxWarnings = 0'
assert_not_contains "$kb" "$(printf '\t')"
for f in README.md AGENTS.md .github/workflows/ci.yml; do
    assert_not_contains "$k/$f" 'mvnw|pom\.xml|\{\{[a-z_]+\}\}'
done
assert_contains "$k/README.md" '^# Demo Service$'
assert_contains "$k/README.md" '^\| Build \| Gradle \(Kotlin DSL, wrapper included\) \|$'
assert_contains "$k/README.md" '^\| Spring Boot \| 4\.'
assert_contains "$k/README.md" '^\| Java \| 25 \|$'
assert_contains "$k/README.md" '^\| Group / artifact \| `com.acme` / `demo` \|$'
assert_contains "$k/README.md" '^\./gradlew build$'
assert_contains "$k/README.md" '^\./gradlew bootRun$'
assert_contains "$k/AGENTS.md" '\./gradlew build'
assert_contains "$kb" '^    implementation\("io\.github\.wimdeblauwe:error-handling-spring-boot-starter:[0-9.]+"\)$'
assert_contains "$k/.github/workflows/ci.yml" 'run: \./gradlew build'
assert_contains "$k/.github/workflows/ci.yml" 'cache: gradle'
assert_contains "$p/README.md" '^\| Build \| Maven \(wrapper included\) \|$'
bash "$S/apply-assets.sh" --project "$k" --db postgresql --access jpa --arch clean --cqrs no --modulith no \
    --openapi-ui scalar >/dev/null || fail "second run failed (i)"
assert_eq 1 "$(grep -c '^checkstyle {' "$kb")" "checkstyle block once"
if linux_docker; then
    (cd "$k" && JAVA_HOME="$jdk" ./gradlew -q build > "$T/i.log" 2>&1) ||
        { fail "gradle build failed"; grep -iE 'error|failed|warning' "$T/i.log" | head -8; }
else
    echo "note: no Linux Docker engine, skipped gradle build"
fi

# --- An existing file with different content is not replaced ---
echo "root = true" > "$q/.editorconfig"
out=$(bash "$S/apply-assets.sh" --project "$q" "${opts[@]}" --no-checkstyle --no-openwiki --no-ci)
assert_eq "root = true" "$(cat "$q/.editorconfig")" "user file kept"
[[ "$out" == *"skip: .editorconfig exists"* ]] || fail "no skip message: $out"

finish
