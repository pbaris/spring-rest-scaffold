# End-to-end results

Date: 2026-12-02 · Spring Boot 4.2.0 · Java 25 (sdkman 25.0.2-open) · Docker 29.10

## How they ran

The plan was to run independent agents (`claude -p`) with the skill as a project-level skill.
The machine's `claude` CLI was **not logged in** ("this login reached its time limit"), so:

- Steps 2-4 (`check-env.sh`, `initializr.sh`, `apply-assets.sh`) ran exactly as `SKILL.md` describes them.
- Steps 5-8 (structure, example, `verify`, commit) were done by the agent of the development session,
  following the `references/`. That agent also wrote the skill, so this is **not an independent test**.
- OpenCode was not checked at that point; see "OpenCode" below.

## Results

| # | Combination | Run by | `./mvnw verify` | Notes |
|---|---|---|---|---|
| a | `none`, clean | scripts + `tests/test_apply_assets.sh` | BUILD SUCCESS | scaffold only, no example code |
| b | `postgresql` + JPA, clean, CQRS, Modulith | session agent | BUILD SUCCESS (5 tests) | Testcontainers PostgreSQL, `ModularityTests`, checkstyle |
| c | `h2` + JDBC, layered | session agent | BUILD SUCCESS (3 tests) | |
| d | `mysql` + JPA, Modulith | `tests/test_apply_assets.sh` | BUILD SUCCESS | scaffold only; found in the final review |

Common to b and c: rule files in the root, no `application.yaml`, one commit.

## What was fixed in the skill

1. **`TestcontainersConfiguration` package-private** (b): tests in sub-packages did not compile.
   → `apply-assets.sh` makes it `public`.
2. **Missing `event_publication` table** (b): Modulith + JPA + `ddl-auto=validate` → the app did not start.
   → New asset `liquibase/000-modulith-event-publication.yaml` (XML since then), the schema Hibernate gives
   for Modulith 2.2. It is added automatically when there is a database and Modulith.
3. **`@Table("note")` with Spring Data JDBC** (c): breaks on H2/Oracle/DB2 because of quoting.
   → `persistence.md` now says not to write names in the annotations.
4. **ProblemDetail**: 404 responses were not ProblemDetail without configuration.
   → `apply-assets.sh` sets `spring.mvc.problemdetails.enabled=true`.
5. **UUID on MySQL** (final review): Liquibase creates `char(36)`, Hibernate expects `binary(16)`.
   → `spring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=CHAR` for MySQL + JPA.
6. **GNU-only commands** (final review): `grep -P`, `sed -i` broke on macOS. → portable versions,
   `tests/test_portability.sh`.

## Independent runs (2026-12-03)

Fresh `claude -p` sessions (Claude Code 2.1.335) in empty folders, with the skill installed globally and the
options given in the prompt (non-interactive, so the clickable questions of step 1 were not exercised).
The system `java` was 21; both agents found JDK 25 through `check-env.sh` on their own.

| # | Combination | `./mvnw verify` (rerun by hand) | Notes |
|---|---|---|---|
| b2 | `postgresql` + JPA, clean, CQRS, Modulith, name "Notes Service" | BUILD SUCCESS (14 tests) | `ModularityTests`, Testcontainers PostgreSQL |
| c2 | `h2` + JDBC, layered | BUILD SUCCESS (8 tests) | |

Checked in both: one commit `chore: initial project scaffold` with no attribution lines, rule files in the
root, XML changelogs only, no YAML, generated `README.md` with the example endpoints in `## API` and nothing
about AI tooling, entities with `@Getter`/`@Setter`/`@EqualsAndHashCode` on the id and no `@Data`.
Nothing in the skill had to change. Initializr picked Spring Modulith `2.2.0-M1` (a milestone) for Boot 4.2.0.

## Clickable questions (2026-12-03)

- **Headless (`claude -p`)**: `AskUserQuestion` is not in the session's tool list, so the skill fell back to
  one text message with every option and its default, as step 1 says.
- **Interactive (`claude` in a terminal, answered by the user)**: two `AskUserQuestion` calls, as step 1 says.
  1. Project (Defaults / Change), Database (`none` first, `postgresql`, `mysql`, `h2`; the rest in the
     question text), Architecture (`clean` first), Spring Modulith (no first).
  2. Data access (asked because a database was chosen), CQRS, Project files (multi-select), Versions
     (Boot 4.2.0 + Java 25 / Change).

  Defaults came first with "(Recommended)". Answers: PostgreSQL, JPA, clean, Modulith, CQRS, OpenWiki left
  out. Result: `./mvnw verify` BUILD SUCCESS (14 tests, rerun by hand), one commit, no `openwiki/`,
  `.openwikiignore` or OpenWiki section in `AGENTS.md`, README with the chosen options. `check-env.sh`
  reported the system Java 21 and the agent went on with JDK 25.

## OWASP review (2026-12-03)

1. **First build** (`claude -p`, `postgresql` + JPA, clean, CQRS, Modulith): `./mvnw verify` BUILD SUCCESS
   (16 tests, rerun by hand). `docs/security/owasp-checklist.md`, `.agents/skills/owasp-review/SKILL.md` and
   the `.claude/skills/owasp-review` link are committed. The agent reviewed the example after verify and
   hardened it (no stack traces or messages in errors, Actuator exposes only `health`, pinned PostgreSQL
   image); it reported the open items (no authentication, Swagger UI in every profile, no rate limiting).
   README: no AI tooling.
2. **Later review**: a new uncommitted controller with SQL built by string concatenation and a fetch of a
   URL taken from a request parameter. A fresh `claude -p "Review my changes."` (no mention of OWASP or
   security) loaded the `owasp-review` skill on its own, read the checklist and reported all 20 items:
   A05 injection and API7 SSRF as high with file:line and fixes, plus API4, API3, A06, API10, A10, API9.

## Spring Security (2026-12-03)

`claude -p`, `postgresql` + JPA, clean, Spring Security: `./mvnw verify` BUILD SUCCESS (14 tests, rerun by
hand). The agent wrote `SecurityConfig` and `OpenApiConfig` in `infrastructure/config/` and MockMvc tests with
`jwt()` plus a `401` case. With `./mvnw spring-boot:run` (PostgreSQL and Keycloak from `compose.yaml`): a token
from the local realm (`user` / `password`, audience `notes-service`) created and read a note; calls without a
token got `401`; `/v3/api-docs` lists the bearer scheme. The OWASP review of the first build found nothing high
and pinned the PostgreSQL image.

## Gradle (2026-12-03)

`claude -p`, Gradle (Kotlin DSL), `postgresql` + JPA, clean, CQRS: `./gradlew build` BUILD SUCCESSFUL (13 tests;
rerun by hand with `--rerun-tasks`, `checkstyleMain` ran). Removing the Javadoc of the application class made
`checkstyleMain` fail, so violations break the Gradle build as they do the Maven one. `README.md`, `AGENTS.md`
and `ci.yml` use `./gradlew` only; `build/` and `.gradle/` are not committed.

## Other databases (2026-12-03)

Each one scaffolded with JPA, clean, CQRS and Modulith, plus the note example of run 1 above (entity with a UUID
id and an `Instant`, Liquibase changeset, persistence test): `./mvnw verify` with Testcontainers.

| Database | First run | Fix in the skill | After the fix |
|---|---|---|---|
| MariaDB | BUILD SUCCESS (16 tests) | none | — |
| Oracle (`gvenzl/oracle-free`) | BUILD SUCCESS (16 tests) | none | — |
| SQL Server | the image needs its licence accepted; then `datetime2` vs `datetimeoffset` for `Instant` | `container-license-acceptance.txt`; `preferred_instant_jdbc_type=TIMESTAMP`, `jdbc.time_zone=UTC` | BUILD SUCCESS (16 tests) |
| Db2 | Initializr's `TestcontainersConfiguration` has no container; licence; `char(36)` vs `binary(16)` for UUID | Db2 container (`icr.io/db2_community/db2:12.1.6.0`); licence file; `preferred_uuid_jdbc_type=CHAR` | BUILD SUCCESS (16 tests) |

The licence files were written with the user's approval; the skill writes them for every SQL Server or Db2
project, as the user decided. Spring Data JDBC was not run on these four.

## OpenCode (2026-12-03)

`opencode run --auto` (OpenCode 2.4.3, model `anthropic/claude-sonnet-5.5` through OpenRouter) in an empty
folder, options in the prompt: `postgresql` + JPA, clean, CQRS. OpenCode found the skill in `~/.agents/skills`
and loaded it on its own. It took about 2 minutes. `./mvnw verify` BUILD SUCCESS (12 tests, rerun by hand).

Checked: one commit `chore: initial project scaffold` with no attribution lines, rule files in the root, XML
changelogs only, `README.md` with `## API` and nothing about AI tooling, no `@Data`, the OWASP checklist and
`owasp-review` skill committed. The agent ran the OWASP review, set `spring.jpa.open-in-view=false` before the
commit and reported the open items (no authentication, no rate limiting, Swagger UI on). Nothing in the skill
had to change.

## OpenAPI, Keycloak, virtual threads (2026-12-03)

`claude -p`, `h2` + JDBC, layered, Spring Security without Keycloak, OpenAPI: `./mvnw verify` BUILD SUCCESS
(13 tests, rerun by hand with `clean`). `OpenApiConfig` and its test came from the script; the agent wrote
`src/main/resources/openapi-readme.md` and Markdown descriptions in `@Tag`, `@Operation` and `@Schema`.
`issuer-uri=${OAUTH2_ISSUER_URI}`, the test issuer in `src/test/resources/config/application.properties`, no
`compose.yaml` and no `keycloak/`. `spring.threads.virtual.enabled=true` is set. Started by hand, `/v3/api-docs`
showed the Markdown file as the description, and the default text once the file was removed.

## Error handling (2026-12-03)

error-handling-spring-boot-starter 5.2.0 declares Spring Boot 4.1; it works on 4.2.0. Tried first in a scratch
project with MockMvc: with `spring.mvc.problemdetails.enabled=true` as well, Spring's handler answered
validation errors and the field errors were lost, so the skill turns it off when the starter is on. 405 and
unknown paths keep Spring Boot's own response; the starter does not handle them.

`claude -p`, `postgresql` + JPA, clean, Modulith, Spring Security without Keycloak, error handling and OpenAPI
by default: `./mvnw verify` BUILD SUCCESS (19 tests, rerun by hand with `clean`). The agent wrote
`note/application/NoteNotFoundException` (no `ResponseStatusException`, no `@RestControllerAdvice`), wired
`UnauthorizedEntryPoint` and `ApiErrorResponseAccessDeniedHandler` from `ErrorHandlingConfig` into
`SecurityConfig` for missing and invalid tokens, and imported both configs in the `@WebMvcTest`. The shared
configuration stayed in `infrastructure/config/` of the root package; `ModularityTests` passes. The OWASP review
found nothing high; it reported `postgres:latest` in `compose.yaml` and the Testcontainers setup.

## Still open

- Spring Data JDBC on MariaDB, SQL Server, Oracle and Db2.
