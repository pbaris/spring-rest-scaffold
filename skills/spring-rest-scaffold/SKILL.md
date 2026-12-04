---
name: spring-rest-scaffold
description: Scaffold a new Spring Boot 4 REST API project with personal standards (Lombok, springdoc, Liquibase, checkstyle, editorconfig, Clean Architecture or layered, optional Spring Modulith and CQRS, OpenWiki docs). Use when the user asks to create, start, generate or scaffold a new Spring Boot or Java REST API project.
license: MIT
compatibility: Requires bash, curl, unzip, jq, git, a JDK 25+, and network access to start.spring.io. Docker is needed for non-embedded databases (Testcontainers).
metadata:
  version: "0.1.0"
---

# Spring REST scaffold

Create a new Spring Boot REST API that follows the user's standards. The rules end up **inside the project**
(`AGENTS.md`, `checkstyle.xml`, `.editorconfig`, `lombok.config` in the root), so they keep applying after setup,
for every IDE, the build (Maven or Gradle) and every agent.

The scripts below live in this skill's directory. Call them by their full path inside it.
Deterministic work is done by the scripts; you do the parts that need judgement (package layout, example code).

## 1. Ask for the options

Read `references/options.md`. Every option below is the user's to set; never fix one silently. Two values are
not options: the user cannot change them, so never ask for them:

- target directory: the current folder if it is empty, otherwise `./<artifactId>`
- name: always the artifactId

The options:

- groupId (`com.example`), artifactId, package (default: groupId + artifactId without hyphens, lowercase)
- database (`none`) and, if any, data access `jpa`/`jdbc` (`jpa`)
- Spring Modulith yes/no (no), architecture `clean`/`layered` (`clean`), CQRS yes/no (no)
- Observability yes/no (no): Prometheus metrics, OpenTelemetry traces, Grafana in `compose.yaml`
- Spring Security yes/no (no): OAuth2 resource server (JWT); with it, Keycloak yes/no (no): a local Keycloak
  in `compose.yaml`, otherwise the issuer comes from `OAUTH2_ISSUER_URI`
- OpenAPI yes/no (yes): springdoc, `OpenApiConfig` with the API description from
  `src/main/resources/openapi-readme.md` (Markdown); with it, the documentation page `swagger`/`scalar`/`both`
  (`swagger`): Swagger UI, Scalar, or both
- error handling yes/no (yes): API errors through error-handling-spring-boot-starter, as ProblemDetail
- `.editorconfig`, checkstyle, OpenWiki, CI with GitHub Actions (all yes)
- Spring Boot (latest stable 4.x, from the Initializr metadata) and Java (25)
- build tool `maven`/`gradle` (`maven`); Gradle means the Kotlin DSL (`build.gradle.kts`)

**Let the user click, not type.** Use your structured question tool (`AskUserQuestion` in Claude Code, the
`question` tool in OpenCode, or your harness's equivalent). Put the default first and mark it "(Recommended)".
Ask in the calls below, in this order, one call at a time. A "Change" answer is followed at once by its own
call for those values, before the next call: never ask them later, and never as a plain-text request in the chat.

1. **Project** (alone): one option that shows the computed values in its description (groupId, artifactId,
   package, and the directory the project goes in), and a second option, "Change".
   - If "Change": the next call asks groupId, artifactId, package, one question per value (three questions).
2. Then, in one call:
   - **Database**: `none`, `postgresql`, `mysql`, `h2`. The others (`mariadb sqlserver oracle db2 hsql derby`)
     go in the question text; the user types them through the free-text answer.
   - **Architecture**: `clean`, `layered`.
   - **Features** (`multiSelect`): Spring Modulith, Observability (metrics, traces, local Grafana), Spring
     Security (JWT resource server), Keycloak (local identity provider in `compose.yaml`; only with Spring
     Security). Say that the default is none. Keycloak without Spring Security is not allowed: say so and ask
     again.
3. Then, in one call:
   - **Data access and CQRS**: `jpa`, `jdbc`, `jpa + CQRS`, `jdbc + CQRS`. Only when database ≠ `none`;
     with no database, CQRS is no.
   - **API** (`multiSelect`): OpenAPI with Swagger UI, OpenAPI with Scalar, error handling
     (error-handling-spring-boot-starter, ProblemDetail). Say that the default is Swagger UI and error
     handling. Swagger UI and Scalar together mean `--openapi-ui both`; neither means `--openapi no`.
   - **Project files** (`multiSelect`): code style (`.editorconfig` and checkstyle), OpenWiki, CI (GitHub
     Actions). Say that the user should tick the ones to keep, that the default is all three, and that they
     can keep only one of `.editorconfig` and checkstyle by typing it.
   - **Versions and build** (last): "Spring Boot <latest> + Java 25, Maven", "Spring Boot <latest> + Java 25,
     Gradle (Kotlin DSL)" and "Change".
   - If "Change": the next call asks Spring Boot, Java, build tool, one question per value (three questions).

In each "Change" question, put the current value first, marked "(Recommended)", and one other sensible value
second (e.g. groupId `com.<name>` from `git config user.name`, Java `26`). Say in the question text that any
other value is typed in the free-text answer. When the artifactId changes, compute the package again from the
new values, unless the user typed a package too.
Fallback: if there is no such tool, ask everything in one message, with each option's choices and its default,
so the user can answer "ok" or change only what they want.

Enforce the rules in `references/options.md`. Do not ask again for options the user already gave.
Pass every value to the scripts explicitly, defaults included.

## 2. Check the environment

```bash
scripts/check-env.sh --java <java> --needs-docker <yes if the database is not none and not h2/hsql/derby, else no>
```

If it reports a problem, show it to the user and stop until it is fixed. A wrong JDK is the most common one:
use the `JAVA_HOME` it suggests for every `./mvnw` or `./gradlew` call below.

**Gradle:** the commands in this skill and its references are written for Maven. With `--build gradle`
use `./gradlew build` for `./mvnw verify`, `./gradlew bootRun` for `./mvnw spring-boot:run` and
`./gradlew bootTestRun` for `./mvnw spring-boot:test-run`. Dependencies go in `build.gradle.kts`.

## 3. Download the base project

```bash
scripts/initializr.sh --out <dir> --group <g> --artifact <a> --name <n> --package <p> \
    --db <db> --access <access> --arch <arch> --cqrs <yes|no> --modulith <yes|no> \
    --observability <yes|no> --security <yes|no> --keycloak <yes|no> --openapi <yes|no> \
    --build <maven|gradle> --java <v> [--boot <v>]
```

It refuses a non-empty target directory. Never delete the user's files to make it pass. The directory follows the artifactId (`./<artifactId>`), so
ask for another artifactId, with the same tool.

## 4. Install the project rules

```bash
scripts/apply-assets.sh --project <dir> --db <db> --access <access> --arch <arch> \
    --cqrs <yes|no> --modulith <yes|no> --observability <yes|no> \
    --security <yes|no> --keycloak <yes|no> --openapi <yes|no> --error-handling <yes|no> \
    --openapi-ui <swagger|scalar|both> [--no-checkstyle] [--no-editorconfig] [--no-openwiki] [--no-ci]
```

This puts the rule files in the project root, adds checkstyle to the build (`pom.xml` or `build.gradle.kts`),
renders `AGENTS.md` and a `README.md` that describes the chosen options, fixes the Initializr code for
checkstyle, turns on virtual threads, and prepares Liquibase when there is a database. With OpenAPI it writes
`OpenApiConfig` and its test. With error handling it adds the starter and its properties, and writes
`ErrorHandlingConfig` (5xx details hidden; with Spring Security also the 401/403 handlers) and its test. It
also installs the OWASP checklist (`docs/security/owasp-checklist.md`) and the `owasp-review` project skill
(`.agents/skills/`, linked from `.claude/skills/`), so every later review checks the OWASP lists too.

## 5. Read only what applies

Always read `references/code-style.md`. Then only the ones that match the options:

- `references/architecture-clean.md` or `references/architecture-layered.md`
- `references/persistence.md` when there is a database
- `references/modulith.md` when Modulith is on
- `references/cqrs.md` when CQRS is on
- `references/security.md` when Spring Security is on

## 6. Write the structure and the example

Create the packages and the small example feature exactly as the references describe, with tests for each
layer. Keep it minimal: the example shows the structure, it is not business code.

- Spring configuration only in `application.properties`. Never create `application.yml`/`.yaml`.
- Schema only through Liquibase changesets.
- Every public type gets a Javadoc comment.
- Add the example endpoints (method, path, one-line purpose) to the `## API` section of `README.md`.
- With OpenAPI: `@Tag` on the example controller, `@Operation(summary, description)` on each method and
  `@Schema(description)` on the request and response records, descriptions in Markdown (see `AGENTS.md`).
  `README.md` is for the people who work on the project: never mention AI tooling in it (agents, `AGENTS.md`,
  `CLAUDE.md`, OpenWiki).

## 7. Verify

```bash
cd <dir> && JAVA_HOME=<jdk> ./mvnw -B verify     # Maven
cd <dir> && JAVA_HOME=<jdk> ./gradlew build      # Gradle
```

It must end with `BUILD SUCCESS` (Gradle: `BUILD SUCCESSFUL`). Fix the code until it does. Never edit `checkstyle.xml`, never skip
checks (`-Dcheckstyle.skip`, `-DskipTests`, `-x test`) and never report success without this output. If it cannot pass
because of the environment (e.g. no Docker), say so plainly.

Then review the example against `docs/security/owasp-checklist.md` in the project, as the `owasp-review`
project skill describes: all 20 items, each a finding, OK or not applicable. Fix the high findings and verify
again. Keep the review short in the wrap-up: the findings left, if any.

## 8. First commit

```bash
cd <dir> && git init && git add -A && git commit -m "chore: initial project scaffold"
```

## 9. Wrap up

Tell the user, briefly:

- the options used and the example endpoints (with OpenAPI: Swagger UI at `/swagger-ui.html` and/or Scalar
  at `/scalar`; the API description goes in `src/main/resources/openapi-readme.md`)
- the rule files in the project root and that `AGENTS.md` holds the rules for future work
- that every code review checks the OWASP Top 10 and API Security Top 10 (`docs/security/owasp-checklist.md`)
- IntelliJ: install the CheckStyle-IDEA plugin and point it to `checkstyle.xml`; VS Code: install the
  recommended extensions
- Spring Security (if chosen): every endpoint except health (and the API docs) needs a token; with Keycloak,
  how to get one from the local Keycloak is in `README.md`; without it, set `OAUTH2_ISSUER_URI` before running
- Observability (if chosen): Grafana at http://localhost:3000 while `./mvnw spring-boot:run` runs
- how to run it locally: `./mvnw spring-boot:run` (with `compose.yaml`, Docker Compose starts the
  database) or `./mvnw spring-boot:test-run` (Db2)
- CI (if chosen): `.github/workflows/ci.yml` runs `./mvnw -B verify` once the project is pushed to GitHub
- OpenWiki (if chosen): run `openwiki --init` in the project to generate the docs (it needs an API key or
  `openwiki integrations install <agent>`); the style rules are already in `openwiki/INSTRUCTIONS.md`
