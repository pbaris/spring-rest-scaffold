# Options

When to read this: before asking the user for options (step 1) and before calling the scripts.

## Options, defaults and rules

| Option | Values | Default | Rule |
|---|---|---|---|
| groupId | free text | `com.example` | |
| artifactId | lowercase, hyphens | ask | |
| target directory | a folder | current folder if empty, otherwise `./<artifactId>` | **fixed**: never asked; must be empty or missing |
| name | = artifactId | = artifactId | **fixed**: never asked |
| package | Java package | groupId + artifactId without hyphens | |
| Spring Boot | from Initializr metadata | latest stable 4.x | omit `--boot` to get the default |
| Java | 25 or newer | `25` | the JDK used for the build must be ≥ this |
| database | `none postgresql mysql mariadb sqlserver oracle db2 h2 hsql derby` | `none` | no `sqlite` |
| data access | `jpa` / `jdbc` | `jpa` | only when database ≠ none |
| Spring Modulith | yes / no | no | |
| architecture | `clean` / `layered` | `clean` | with Modulith it applies **inside each module** |
| CQRS | yes / no | no | **not allowed** when database = none |
| Spring Security | yes / no | no | OAuth2 resource server (JWT) |
| Keycloak | yes / no | no | only with Spring Security: local Keycloak with a test realm in `compose.yaml`; without it the issuer comes from `OAUTH2_ISSUER_URI` |
| error handling | yes / no | yes | error-handling-spring-boot-starter (not on Initializr; `apply-assets.sh` adds it), ProblemDetail format |
| OpenAPI | yes / no | yes | springdoc-openapi, `OpenApiConfig`, API description from `openapi-readme.md` |
| OpenAPI page | `swagger` / `scalar` / `both` | `swagger` | only with OpenAPI: Swagger UI (`/swagger-ui.html`), Scalar (`/scalar`) or both |
| Observability | yes / no | no | Prometheus metrics, OpenTelemetry traces, Grafana LGTM in `compose.yaml` |
| `.editorconfig` | yes / no | yes | |
| checkstyle | yes / no | yes | |
| OpenWiki | yes / no | yes | |
| CI (GitHub Actions) | yes / no | yes | `.github/workflows/ci.yml` runs `./mvnw -B verify` or `./gradlew build` |
| build tool | `maven` / `gradle` | `maven` | `gradle` = Kotlin DSL (`build.gradle.kts`) |

If the user asks for a combination that is not allowed, explain why in one sentence and ask again.

## What each option adds

- Always: `web, actuator, validation, lombok` + `lombok.config`, `AGENTS.md`, `CLAUDE.md`,
  `README.md` (the chosen options, build/run, API, structure; nothing about AI tooling),
  `docs/security/owasp-checklist.md`, the `owasp-review` project skill, and
  `spring.threads.virtual.enabled=true` (requests run on virtual threads).
- Error handling: `apply-assets.sh` adds `io.github.wimdeblauwe:error-handling-spring-boot-starter` to
  `pom.xml` or `build.gradle.kts`, in the version that the compatibility table of the starter's README lists for
  the project's Spring Boot minor (the nearest older minor if it is not listed yet, with a warning; a pinned
  version if the table cannot be read). It sets `error.handling.*` (ProblemDetail format, 4xx logged at
  DEBUG, 5xx at ERROR with the stack trace) and writes `ErrorHandlingConfig` and its test: 5xx responses get a
  fixed text; with Spring Security it also has the 401/403 handlers that `SecurityConfig` uses (see
  `security.md`). Without it, `spring.mvc.problemdetails.enabled=true` (Spring's own ProblemDetail). The two
  are never on together: Spring's handler would answer validation errors first, without the field errors.
- OpenAPI: `springdoc-openapi` (the Swagger UI starter). With `--openapi-ui scalar` `apply-assets.sh` replaces
  it with `springdoc-openapi-starter-webmvc-scalar` in the same version; with `both` it adds that next to it.
  `apply-assets.sh` writes `OpenApiConfig` (in `infrastructure/config/` or
  `config/`) and its test: it reads the API description from `src/main/resources/openapi-readme.md`
  (Markdown) at startup when the file exists, otherwise it uses a short default text; with Spring Security it
  also declares the bearer scheme (the Authorize button). You document the endpoints in Markdown
  (`@Operation`, `@Schema`), see `AGENTS.md`.
- Container images: Initializr writes `:latest`; `apply-assets.sh` pins them in `compose.yaml` and the tests to
  the tags in `PINNED_IMAGES` (`scripts/lib/options.sh`): a major or LTS line, e.g. `postgres:19`.
- Database: driver + `data-jpa`/`data-jdbc` + `liquibase`. Non-embedded databases also get `testcontainers`
  (tests need Docker). Embedded: `h2`, `hsql`, `derby`. `postgresql`, `mysql`, `mariadb`, `sqlserver` and
  `oracle` also get `docker-compose` (Initializr writes `compose.yaml`), so `spring-boot:run` starts the
  database locally; `db2` has no Compose support and runs with `spring-boot:test-run`.
- Modulith: `modulith` + a `ModularityTests` test (you write it, see `modulith.md`).
- Observability: `prometheus`, `opentelemetry`, `docker-compose` (Initializr adds `grafana/otel-lgtm` to
  `compose.yaml`). `apply-assets.sh` exposes `health,prometheus`, samples every trace locally and removes the
  Grafana container from `TestcontainersConfiguration`, so tests do not start it.
- Spring Security: `oauth2-resource-server`. `apply-assets.sh` sets the JWT `issuer-uri` and `audiences`.
  You write `SecurityConfig` (see `security.md`).
  - With Keycloak: also `docker-compose`; the issuer is the local Keycloak (pinned version, added to
    `compose.yaml`), with `keycloak/<artifactId>-realm.json` (client `<artifactId>-client`, audience
    `<artifactId>`, user `user` / `password`).
  - Without Keycloak: `issuer-uri=${OAUTH2_ISSUER_URI}`, so the application does not start without the
    identity provider's issuer; tests get a placeholder issuer in
    `src/test/resources/config/application.properties`.

## Script flags

```bash
scripts/check-env.sh --java 25 --needs-docker yes|no
scripts/initializr.sh --out DIR --group G --artifact A [--name N] [--package P] [--boot V] [--java 25] \
    [--db none] [--access none|jpa|jdbc] [--arch clean|layered] [--cqrs yes|no] [--modulith yes|no] \
    [--observability yes|no] [--security yes|no] [--keycloak yes|no] [--openapi yes|no] [--build maven|gradle]
scripts/apply-assets.sh --project DIR --db X --access Y --arch Z --cqrs yes|no --modulith yes|no \
    [--observability yes|no] [--security yes|no] [--keycloak yes|no] [--openapi yes|no] \
    [--error-handling yes|no] [--openapi-ui swagger|scalar|both] [--no-checkstyle] [--no-editorconfig] [--no-openwiki] [--no-ci]
```

`apply-assets.sh` finds the build tool itself (`pom.xml` or `build.gradle.kts`).
`--access` is `none` when `--db none`. Pass the same option values to both scripts.
`--needs-docker yes` when the database is not `none` and not embedded.
`--keycloak yes` needs `--security yes`.
