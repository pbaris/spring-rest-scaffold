# Options

When to read this: before asking the user for options (step 1) and before calling the scripts.

## Options, defaults and rules

| Option | Values | Default | Rule |
|---|---|---|---|
| groupId | free text | `com.example` | |
| artifactId | lowercase, hyphens | ask | |
| target directory | a folder | current folder if empty, otherwise `./<artifactId>` | must be empty or missing |
| name | free text | = artifactId | |
| package | Java package | groupId + artifactId without hyphens | |
| Spring Boot | from Initializr metadata | latest stable 4.x | omit `--boot` to get the default |
| Java | 25 or newer | `25` | the JDK used for the build must be ≥ this |
| database | `none postgresql mysql mariadb sqlserver oracle db2 h2 hsql derby` | `none` | no `sqlite` |
| data access | `jpa` / `jdbc` | `jpa` | only when database ≠ none |
| Spring Modulith | yes / no | no | |
| architecture | `clean` / `layered` | `clean` | with Modulith it applies **inside each module** |
| CQRS | yes / no | no | **not allowed** when database = none |
| Spring Security | yes / no | no | OAuth2 resource server (JWT); Keycloak with a test realm in `compose.yaml` |
| Observability | yes / no | no | Prometheus metrics, OpenTelemetry traces, Grafana LGTM in `compose.yaml` |
| `.editorconfig` | yes / no | yes | |
| checkstyle | yes / no | yes | |
| OpenWiki | yes / no | yes | |
| CI (GitHub Actions) | yes / no | yes | `.github/workflows/ci.yml` runs `./mvnw -B verify` or `./gradlew build` |
| build tool | `maven` / `gradle` | `maven` | `gradle` = Kotlin DSL (`build.gradle.kts`) |

If the user asks for a combination that is not allowed, explain why in one sentence and ask again.

## What each option adds

- Always: `web, actuator, validation, lombok, springdoc-openapi` + `lombok.config`, `AGENTS.md`, `CLAUDE.md`,
  `README.md` (the chosen options, build/run, API, structure; nothing about AI tooling),
  `docs/security/owasp-checklist.md` and the `owasp-review` project skill.
- Database: driver + `data-jpa`/`data-jdbc` + `liquibase`. Non-embedded databases also get `testcontainers`
  (tests need Docker). Embedded: `h2`, `hsql`, `derby`. `postgresql`, `mysql`, `mariadb`, `sqlserver` and
  `oracle` also get `docker-compose` (Initializr writes `compose.yaml`), so `spring-boot:run` starts the
  database locally; `db2` has no Compose support and runs with `spring-boot:test-run`.
- Modulith: `modulith` + a `ModularityTests` test (you write it, see `modulith.md`).
- Observability: `prometheus`, `opentelemetry`, `docker-compose` (Initializr adds `grafana/otel-lgtm` to
  `compose.yaml`). `apply-assets.sh` exposes `health,prometheus`, samples every trace locally and removes the
  Grafana container from `TestcontainersConfiguration`, so tests do not start it.
- Spring Security: `oauth2-resource-server`, `docker-compose`. `apply-assets.sh` sets the JWT `issuer-uri` and
  `audiences`, adds Keycloak (pinned version) to `compose.yaml` and writes `keycloak/<artifactId>-realm.json`
  (client `<artifactId>-client`, audience `<artifactId>`, user `user` / `password`). You write `SecurityConfig`
  (see `security.md`).

## Script flags

```bash
scripts/check-env.sh --java 25 --needs-docker yes|no
scripts/initializr.sh --out DIR --group G --artifact A [--name N] [--package P] [--boot V] [--java 25] \
    [--db none] [--access none|jpa|jdbc] [--arch clean|layered] [--cqrs yes|no] [--modulith yes|no] \
    [--observability yes|no] [--security yes|no] [--build maven|gradle]
scripts/apply-assets.sh --project DIR --db X --access Y --arch Z --cqrs yes|no --modulith yes|no \
    [--observability yes|no] [--security yes|no] [--no-checkstyle] [--no-editorconfig] [--no-openwiki] [--no-ci]
```

`apply-assets.sh` finds the build tool itself (`pom.xml` or `build.gradle.kts`).
`--access` is `none` when `--db none`. Pass the same option values to both scripts.
`--needs-docker yes` when the database is not `none` and not embedded.
