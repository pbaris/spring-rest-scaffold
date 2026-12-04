#!/usr/bin/env bash
# render_template: keeps only the blocks of the given flags (offline).
source "$(dirname "$0")/lib.sh"
source "$SKILL_DIR/scripts/lib/template.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

cat > "$T/t" <<'EOF'
A
<!-- if:db -->
B
<!-- endif:db -->
<!-- if:cqrs -->
C
<!-- endif:cqrs -->
EOF

assert_eq $'A\nB' "$(render_template "$T/t" db)" "db block kept"
assert_eq "A" "$(render_template "$T/t")" "no flags"
assert_eq $'A\nB\nC' "$(render_template "$T/t" cqrs db)" "flag order does not matter"
render_template "$T/t" db cqrs > "$T/out"
assert_not_contains "$T/out" '<!--'

cat > "$T/nested" <<'EOF'
<!-- if:db -->
<!-- if:cqrs -->
X
<!-- endif:cqrs -->
<!-- endif:db -->
EOF
assert_fails render_template "$T/nested" db cqrs

cat > "$T/unclosed" <<'EOF'
<!-- if:db -->
X
EOF
assert_fails render_template "$T/unclosed" db

# fill_placeholders: {{key}} → value; a placeholder left without a value is an error.
printf 'Hi {{name}}, v{{boot}} {{name}}\n' > "$T/ph"
assert_eq 'Hi demo app, v4.2.0 demo app' "$(fill_placeholders "$T/ph" 'name=demo app' boot=4.2.0)" "placeholders filled"
printf 'x {{missing}}\n' > "$T/ph2"
assert_fails fill_placeholders "$T/ph2" name=demo

# --- README.md.tmpl: describes the options, never the AI tooling ---
R="$SKILL_DIR/assets/README.md.tmpl"
for fl in "arch-clean nodb" "arch-layered db container-db jpa cqrs modulith checkstyle editorconfig" \
    "arch-clean db embedded-db jdbc"; do
    # shellcheck disable=SC2086
    render_template "$R" $fl > "$T/readme" || { fail "README render failed: $fl"; continue; }
    assert_not_contains "$T/readme" '[Oo]pen[Ww]iki|AGENTS\.md|CLAUDE\.md|[Aa]gent|\bAI\b|Claude|LLM|caveman|skill'
    for h in '^# \{\{name\}\}$' '^## Options$' '^\| CQRS \| \{\{cqrs\}\} \|$' '^## Getting started$' '^## API$' \
        '^## Project structure$' '^## Tests$' '^## Configuration$' '^## Security$'; do
        assert_contains "$T/readme" "$h"
    done
done

# Container databases run locally with Docker Compose; Db2 (no Compose support) with Testcontainers.
render_template "$R" arch-clean db container-db compose jpa > "$T/readme-compose" || fail "README render failed: compose"
assert_contains "$T/readme-compose" '^\{\{run\}\}$'
assert_contains "$T/readme-compose" 'compose\.yaml'
assert_contains "$T/readme-compose" 'spring.docker.compose.enabled=false'
assert_not_contains "$T/readme-compose" '\{\{test_run\}\}'
render_template "$R" arch-clean db container-db testcontainers-run jdbc > "$T/readme-tc" || fail "README render failed: no compose"
assert_contains "$T/readme-tc" '\{\{test_run\}\}'
assert_not_contains "$T/readme-tc" 'compose\.yaml'
render_template "$R" arch-clean nodb observability > "$T/readme-obs" || fail "README render failed: observability"
assert_contains "$T/readme-obs" '^## Observability$'
assert_contains "$T/readme-obs" 'localhost:3000'
render_template "$SKILL_DIR/assets/AGENTS.md.tmpl" arch-clean observability > "$T/agents-obs" || fail "AGENTS render failed"
assert_contains "$T/agents-obs" '^## Observability$'
render_template "$R" arch-clean nodb security security-openapi keycloak openapi > "$T/readme-sec" || fail "README render failed: security"
for x in '^### Authentication$' 'localhost:8180' 'grant_type=password' 'Authorization: Bearer'; do
    assert_contains "$T/readme-sec" "$x"
done
render_template "$SKILL_DIR/assets/AGENTS.md.tmpl" arch-clean security security-openapi keycloak openapi > "$T/agents-sec" || fail "AGENTS render failed"
for x in '^## Authentication$' 'references|SecurityConfig' 'jwt\(\)'; do
    assert_contains "$T/agents-sec" "$x"
done
# OpenAPI UI: Swagger UI, Scalar or both; each one gets its link and its own line on tokens.
A="$SKILL_DIR/assets/AGENTS.md.tmpl"
render_template "$R" arch-clean nodb openapi swagger ui-swagger > "$T/readme-swagger" || fail "README render failed: swagger"
assert_contains "$T/readme-swagger" 'localhost:8080/swagger-ui\.html'
assert_not_contains "$T/readme-swagger" '[Ss]calar'
render_template "$R" arch-clean nodb openapi scalar ui-scalar security security-openapi security-scalar keycloak \
    > "$T/readme-scalar" || fail "README render failed: scalar"
assert_contains "$T/readme-scalar" 'localhost:8080/scalar'
assert_contains "$T/readme-scalar" '^\| API documentation \| springdoc-openapi \(Scalar\) \|$'
assert_contains "$T/readme-scalar" 'In Scalar'
assert_not_contains "$T/readme-scalar" '[Ss]wagger'
render_template "$R" arch-clean nodb openapi swagger scalar ui-both > "$T/readme-both" || fail "README render failed: both"
assert_contains "$T/readme-both" 'swagger-ui\.html'
assert_contains "$T/readme-both" 'localhost:8080/scalar'
assert_contains "$T/readme-both" '^\| API documentation \| springdoc-openapi \(Swagger UI and Scalar\) \|$'
assert_eq 1 "$(grep -c '^| API documentation |' "$T/readme-both")" "one API documentation row"
render_template "$A" arch-clean openapi scalar security security-openapi security-scalar > "$T/agents-scalar" ||
    fail "AGENTS render failed: scalar"
assert_contains "$T/agents-scalar" '`/scalar`'
assert_not_contains "$T/agents-scalar" '[Ss]wagger'
render_template "$A" arch-clean openapi swagger scalar security security-openapi security-swagger security-scalar \
    > "$T/agents-both" || fail "AGENTS render failed: both"
assert_contains "$T/agents-both" '`/swagger-ui\.html`'
assert_contains "$T/agents-both" '`/scalar`'
render_template "$R" arch-clean nodb error-handling > "$T/readme-eh" || fail "README render failed: error handling"
assert_contains "$T/readme-eh" 'error-handling-spring-boot-starter'
assert_eq 1 "$(grep -c '^| Error responses |' "$T/readme-eh")" "one error responses row"
render_template "$R" arch-clean nodb spring-problemdetails > "$T/readme-pd" || fail "README render failed: problemdetails"
assert_not_contains "$T/readme-pd" 'error-handling-spring-boot-starter'
assert_contains "$T/readme-pd" '^\| Error responses \| ProblemDetail \(RFC 9457\) \|$'
render_template "$SKILL_DIR/assets/AGENTS.md.tmpl" arch-clean error-handling > "$T/agents-eh" || fail "AGENTS render failed: eh"
assert_contains "$T/agents-eh" '^## Errors$'
assert_contains "$T/agents-eh" '@ResponseErrorCode'
render_template "$R" arch-clean nodb ci > "$T/readme-ci" || fail "README render failed: ci"
assert_contains "$T/readme-ci" '^## Continuous integration$'
render_template "$R" arch-clean nodb > "$T/readme-noci"
assert_not_contains "$T/readme-noci" 'Continuous integration'
assert_not_contains "$T/readme-noci" '^## Observability$'
assert_not_contains "$T/readme-noci" 'Authentication'
# The security reference shows a checkstyle-checked SecurityConfig and an MVC test with a mock JWT.
SR="$SKILL_DIR/references/security.md"
assert_contains "$SR" '^public class SecurityConfig \{'
assert_contains "$SR" 'SessionCreationPolicy.STATELESS'
assert_contains "$SR" 'jwt\(\)'
assert_contains "$SR" 'OAUTH2_ISSUER_URI'
assert_contains "$SKILL_DIR/SKILL.md" 'references/security.md'

# Build commands are placeholders: the same template serves Maven and Gradle.
for f in "$R" "$SKILL_DIR/assets/AGENTS.md.tmpl" "$SKILL_DIR/assets/github/ci.yml.tmpl"; do
    assert_not_contains "$f" 'mvnw|gradlew'
done

# --- The real AGENTS.md.tmpl ---
TMPL="$SKILL_DIR/assets/AGENTS.md.tmpl"
render_template "$TMPL" arch-clean > "$T/min" || fail "template does not render"
for h in '^## Architecture' '^## Code style' '^## Configuration' '^## Documentation style' '^## Git commits' '^## Lombok'; do
    assert_contains "$T/min" "$h"
done
for x in Liquibase CQRS Modulith ModularityTests CheckStyle-IDEA openwiki/; do
    assert_not_contains "$T/min" "$x"
done

render_template "$TMPL" db cqrs modulith arch-clean checkstyle openwiki > "$T/full" || fail "full render failed"
for x in Liquibase 'command/' 'query/' ModularityTests 'checkstyle.xml' CheckStyle-IDEA 'openwiki/' 'application/'; do
    assert_contains "$T/full" "$x"
done

assert_contains "$T/full" 'db.changelog-master.xml'
assert_not_contains "$T/full" 'changelog-master.yaml'
# The agent instructions show XML changelogs only.
for f in persistence.md modulith.md; do
    assert_not_contains "$SKILL_DIR/references/$f" '(changelog|changes/).*\.yaml|^```yaml'
done
assert_contains "$SKILL_DIR/references/persistence.md" '^```xml'

# Git and Lombok rules are written out, in every render.
assert_not_contains "$T/min" 'To be defined'
for x in 'Co-Authored-By' 'under 90 characters' 'application-local.properties' '@RequiredArgsConstructor' \
    '@NoArgsConstructor\(access = AccessLevel.PRIVATE\)' 'Never use `@Data`' '@EqualsAndHashCode.Include'; do
    assert_contains "$T/min" "$x"
done
# Security review: every review checks the OWASP lists, through a project skill or the checklist.
for x in '^## Security review$' 'owasp-review' 'docs/security/owasp-checklist.md' 'every code review'; do
    assert_contains "$T/min" "$x"
done
CK="$SKILL_DIR/assets/security/owasp-checklist.md"
assert_eq 10 "$(grep -cE '^### A(0[1-9]|10):2025 - ' "$CK")" "OWASP Top 10:2025 items"
assert_eq 10 "$(grep -cE '^### API([1-9]|10):2023 - ' "$CK")" "OWASP API Security Top 10:2023 items"
OS="$SKILL_DIR/assets/skills/owasp-review"
bash "$REPO_ROOT/tests/validate-skill.sh" "$OS" || fail "owasp-review skill is not a valid skill"
assert_contains "$OS/SKILL.md" 'docs/security/owasp-checklist.md'
# The first build gets the same review, before the first commit.
assert_contains "$SKILL_DIR/SKILL.md" 'owasp-review'

# The Lombok reference shows both patterns as checkstyle-checked examples.
CS="$SKILL_DIR/references/code-style.md"
assert_contains "$CS" '^@NoArgsConstructor\(access = AccessLevel.PRIVATE\)$'
assert_contains "$CS" '^public final class SearchLinks \{'
assert_contains "$CS" '^@EqualsAndHashCode\(onlyExplicitlyIncluded = true\)$'
assert_not_contains "$CS" 'private [A-Za-z]+\(\) \{\}'
assert_not_contains "$SKILL_DIR/references/persistence.md" 'protected no-args constructor'

render_template "$TMPL" arch-layered > "$T/layered" || fail "layered render failed"
assert_contains "$T/layered" 'service/'
assert_not_contains "$T/layered" 'application/'

# The caveman style is written out, with no dependency on the caveman skill.
I="$SKILL_DIR/assets/openwiki/INSTRUCTIONS.md"
assert_contains "$I" 'short'
assert_not_contains "$I" 'TBD'
assert_not_contains "$I" '(skill|/caveman)'
assert_contains "$SKILL_DIR/assets/openwikiignore" '^target/$'
assert_contains "$SKILL_DIR/assets/openwikiignore" '^\.mvn/$'

finish
