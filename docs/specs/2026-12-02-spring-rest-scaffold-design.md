# spring-rest-scaffold — Design

Date: 2026-12-02 · Status: approved (later changes in section 8)

## 1. Purpose and why

An **Agent Skill** that sets up a new **Spring Boot REST API** project with the user's personal standards.
The user tells the agent "new REST API project". The agent asks for the options and produces a project that
always starts with the same dependencies, the same configuration files and the same rules.

Why:
- So the same setup is not done by hand every time.
- So the rules (architecture, code style, documentation style and later commits/Lombok) **live inside the
  project** and apply to every agent that works on it afterwards, not only at setup time.
- So it works in every tool: Claude Code, OpenCode and any other tool that supports Agent Skills.
- The user wants to **learn** how a skill is built. The files must be readable and explain the "why", not be
  "magic".

## 2. Goals / Non-goals / Anti-goals

**Goals**
- One skill, written once, installed globally for every tool.
- Defaults: **Spring Boot 4** (latest stable 4.x) and **Java 25**. Spring configuration is written in
  **`application.properties`**, not YAML.
- Always included: `web`, `actuator`, `validation`, `springdoc` (Swagger UI), `lombok` + `lombok.config`, `AGENTS.md`.
- The rules apply **for the whole life of the project and inside the IDE**, not only at setup. All rule files
  (`.editorconfig`, `checkstyle.xml`, `lombok.config`, `AGENTS.md`) go in the **project root**, where IntelliJ,
  VS Code, Maven and agents find them on their own.
- Options:
  - **database**: none (default) or one of those Spring Initializr offers
  - **data access**: JPA or JDBC (only with a database). **Liquibase** is added automatically.
  - **Spring Modulith**: yes/no
  - **architecture**: layered or Clean Architecture (domain / application / infrastructure)
  - **CQRS**: yes/no, per project (only with a database)
  - **optional files**: `.editorconfig`, `checkstyle.xml`, OpenWiki
- The generated code, and the code written later, follows the user's `checkstyle.xml` and `.editorconfig`.
- OpenWiki set up so that documentation is written in caveman style.

**Non-goals (v1)**
- Maven only. Maybe Gradle later.
- It does not add features to an existing project. It only sets up new ones.
- It does not produce business code beyond a minimal example that shows the structure.
- We do not write our own Initializr. The base comes from start.spring.io.
- Rules for git commits and for Lombok usage: **next phase**. `AGENTS.md` keeps an empty section ready.

**Anti-goals (failure even if it "works")**
- The new project does not build or does not pass `./mvnw verify` (checkstyle included) on the first try.
- The rules exist only in the skill and are lost after setup.
- The IDE formats code differently from what checkstyle checks in the build.
- It depends on a feature of one tool and breaks in OpenCode.
- The caveman style requires the caveman skill to be installed.
- Allowed combinations that do not fit: CQRS without a database, or Modulith with layered at the top level.

## 3. Constraints (from research)

- **Agent Skills spec** (agentskills.io): folder `<name>/SKILL.md`. Required: `name` (lowercase/digits/hyphens,
  same as the folder) and `description` (≤1024 characters, what it does and when to use it). Optional
  sub-folders `scripts/`, `references/`, `assets/`. `SKILL.md` stays under 500 lines and its references are one
  level deep.
- **Portability**: only `name`, `description`, `license`, `compatibility`, `metadata` in the frontmatter.
- **Install folders**: Claude Code `~/.claude/skills/` (confirmed). OpenCode `~/.config/opencode/skills/` and
  also `~/.claude/skills/` and `~/.agents/skills/` (confirmed). Codex `~/.agents/skills/` (**unconfirmed**,
  checked during implementation).
- **OpenWiki**: CLI on Node 22+. Style instructions in `openwiki/INSTRUCTIONS.md`, which is not rewritten.
  Optional `.openwikiignore`. In `AGENTS.md` it touches only the block between `<!-- OPENWIKI:START/END -->`.
  It updates `CLAUDE.md` only if it already exists. `--init` needs an API key or an agent integration.
- **Spring Initializr**: `https://start.spring.io/starter.zip` with `type=maven-project, language, bootVersion,
  javaVersion, groupId, artifactId, name, packageName, dependencies`. The available databases, dependency IDs,
  Boot and Java versions are read **dynamically** from `https://start.spring.io/metadata/client`, so the options
  always match the Initializr's. When `testcontainers` is given with a database driver, Initializr generates
  `TestcontainersConfiguration` with `@ServiceConnection` on its own.
- **The user's checkstyle.xml**: based on Google style but with indent 4, line length 160, import order
  STATIC → JAVA → THIRD_PARTY. It requires **Javadoc on every public/protected type** (`MissingJavadocType`), and
  `SummaryJavadoc` and `JavadocParagraph` check its format too. It uses recent modules (`AvoidModuleImport`,
  `COMPACT_COMPILATION_UNIT`, `JavadocMissingLeadingAsterisk`), so it needs a recent Checkstyle version.
  The Initializr code (e.g. the `*Application` class, the test) does **not** pass as is and must be fixed.

## 4. Approaches

| | Approach | Pros | Cons |
|---|---|---|---|
| A | Instructions only: the agent writes everything | flexible, quick to start | different every time, it can forget things |
| **B** | **Hybrid: Initializr for the base, files from `assets/` as they are, the agent writes only the structure, guided by `references/`** | stable where it matters, flexible where needed, educational | needs network access to start.spring.io |
| C | A script generator that does everything | fully deterministic | every option is code, effectively our own Initializr |

**The user chose B.**

## 5. The design

### 5.1 Repo structure

```
spring-rest-scaffold/                     ← git repo
├── README.md                             ← what it is, installation, how it works (educational)
├── install.sh                            ← symlinks the skill into the tools' folders
├── docs/specs/                           ← this document
└── skills/
    └── spring-rest-scaffold/             ← the skill (name = folder)
        ├── SKILL.md                      ← flow: questions → Initializr → assets → structure → check → git
        ├── references/                   ← the agent reads them only when they apply
        │   ├── options.md                ← options, defaults, combination rules, option → dependency IDs
        │   ├── code-style.md             ← how to write code that passes checkstyle (Javadoc, imports, …)
        │   ├── persistence.md            ← JPA/JDBC, Liquibase, Testcontainers
        │   ├── architecture-layered.md
        │   ├── architecture-clean.md     ← domain / application / infrastructure (+ web)
        │   ├── modulith.md
        │   └── cqrs.md
        ├── scripts/
        │   └── initializr.sh             ← downloads and unzips from start.spring.io
        └── assets/                       ← copied as they are, or nearly
            ├── editorconfig              ← the user's file, as is → .editorconfig in the root
            ├── checkstyle.xml            ← the user's file, as is → root
            ├── lombok.config             ← the user's file, as is (always included) → root
            ├── vscode/                   ← settings.json, extensions.json → .vscode/
            ├── AGENTS.md.tmpl
            ├── openwiki/INSTRUCTIONS.md  ← caveman style, written out
            └── openwikiignore
```

The repo and the skill have the same name. The skill is in `skills/` so the repo can later become a Claude Code
plugin too, without changing the structure.

### 5.2 Installation (`install.sh`)

It creates symlinks of `skills/spring-rest-scaffold` in `~/.claude/skills/` and `~/.agents/skills/`.
That covers Claude Code, OpenCode and, if confirmed, Codex. Every change in the repo applies at once.
It is idempotent, has `--uninstall` and never touches anything that is not its own symlink.

### 5.3 Options and combinations

| Option | Values | Default | Rule |
|---|---|---|---|
| groupId / artifactId / name / package | free | from the name | |
| Boot version | from metadata | latest stable **4.x** | |
| Java version | from metadata | **25** | |
| Database | `none` + the databases Initializr has | `none` | |
| Access | `jpa` / `jdbc` | `jpa` | only if database ≠ none |
| Modulith | yes/no | no | |
| Architecture | `layered` / `clean` | `clean` | with Modulith: applied **inside each module** |
| CQRS | yes/no | no | **not allowed** if database = none |
| editorconfig / checkstyle / openwiki | yes/no | all yes | |

If the user asks for a combination that is not allowed, the agent explains why and asks again.

### 5.4 Architectures

**Layered**: `web` (controllers, DTOs) → `service` → `repository` (with a database), plus `config`.

**Clean Architecture**: one Maven module with packages (not multi-module):
- `domain`: entities, value objects, domain events, repository interfaces. Depends on nothing.
- `application`: use cases per feature. With CQRS it is split into `command/` and `query/` handlers.
  Depends only on `domain`.
- `infrastructure`: repository implementations (JPA/JDBC), external systems, config.
- `web`: REST controllers, request/response DTOs, error handling (ProblemDetail). Calls `application`.

The inspiration is the user's .NET examples (ardalis/CleanArchitecture, amantinband/clean-architecture):
organisation per feature inside `application`, a separate API layer. .NET patterns (e.g. MediatR) are not
copied. Handlers are plain Spring beans.

**Modulith**: one top-level package per module (e.g. `com.acme.app.orders`). The chosen architecture is applied
inside each module. A `ModularityTests` (`ApplicationModules.of(...).verify()`) checks the module boundaries.

**CQRS**: separate command and query handlers on the same datasource. Separate read models: not in v1.

### 5.5 Skill flow (SKILL.md)

1. **Questions**: all together, with the defaults filled in, so the user can answer "ok" or change what they
   want. The lists of databases and versions come from the Initializr metadata.
2. **Base**: `scripts/initializr.sh` calls start.spring.io with the dependencies from `options.md`.
   Always: `web, actuator, validation, lombok`. With a database: driver, `data-jpa|data-jdbc`, `liquibase`,
   `testcontainers`. With Modulith: `modulith`. springdoc exists in Initializr as `springdoc-openapi` and is
   always included. `testcontainers` is added only for databases that run in a container. Embedded databases
   (`h2`, `hsql`, `derby`) do not need it. `sqlite` is not offered, because Hibernate and Liquibase do not
   support it well.
3. **Assets**: copy the chosen files **to the project root**. `lombok.config` is always included.
   With checkstyle, `maven-checkstyle-plugin` is added in the `validate` phase, with
   `configLocation=${project.basedir}/checkstyle.xml` and `failOnViolation=true`, so violations break the build.
   The IDE and Maven read **the same file**, so there is no second copy that can drift.
4. **Structure**: the agent reads only the references that apply. It creates the packages and a minimal
   example: one feature with an endpoint, a use case and, with a database, an entity, a repository and a
   Liquibase changeset. The whole example comes with tests.
5. **Persistence**: `db/changelog/db.changelog-master.yaml` and, in `application.properties`,
   `spring.jpa.hibernate.ddl-auto=validate`. All Spring configuration (datasource, actuator, springdoc) is
   written in `application.properties`. YAML is only for the Liquibase changelog, which is not Spring
   configuration. Tests run with **Testcontainers** (a real database in Docker). Without Docker the agent says
   so plainly and does not present it as success.
6. **Fixes for checkstyle**: Javadoc and format in the code Initializr generated.
7. **Check**: `./mvnw verify` must pass. The agent does not say it is done before it passes.
8. **git**: `git init` and an initial commit.
9. **OpenWiki**: `openwiki/INSTRUCTIONS.md` and `.openwikiignore` are added. `openwiki --init` is not run
   automatically. The agent tells the user the command.

### 5.6 Rules that stay in the project

All in the **project root**, so they apply to people, the IDE, the build and agents:

| File | Read by |
|---|---|
| `.editorconfig` | IntelliJ (built in, with the `ij_*` settings), VS Code (with the EditorConfig extension), most editors |
| `checkstyle.xml` | Maven (`verify`), IntelliJ (CheckStyle-IDEA plugin), VS Code ("Checkstyle for Java" extension) |
| `lombok.config` | the Lombok compiler, in every IDE and in Maven |
| `AGENTS.md` / `CLAUDE.md` | agents |
| `.vscode/settings.json`, `.vscode/extensions.json` | VS Code: points to the root `checkstyle.xml` and recommends the extensions |

Nothing goes in `.idea/` for IntelliJ, because it is usually in `.gitignore`. The project README says in one
line to install CheckStyle-IDEA and point it to the root `checkstyle.xml`.

In detail:

- `AGENTS.md` with the sections:
  - architecture and how to add a new feature/module
  - code style: follow checkstyle and editorconfig, a summary of the rules that "catch" most often (Javadoc,
    import order)
  - database: schema changes only through a Liquibase changeset
  - documentation style (caveman)
  - `## Git commits` and `## Lombok`: empty, for the next phase

  It is built from a template and keeps only the sections that apply.
- `CLAUDE.md`: only the line `@AGENTS.md`. It is added before OpenWiki.
- `openwiki/INSTRUCTIONS.md`: caveman style written out (short sentences, no filler, lists, technical terms
  kept as they are).

## 6. Decisions by the builder (for the user to review)

- The default architecture is `clean`. The REST layer is called `web` and is a 4th package next to
  domain/application/infrastructure.
- Clean Architecture in one Maven module with packages, not multi-module.
- Checkstyle breaks the build (`failOnViolation`) when chosen.
- Testcontainers for tests when there is a database (needs Docker).
- CQRS without separate read models in v1.
- `openwiki --init` is not run automatically.
- For VS Code, `.vscode/settings.json` and `extensions.json` are added. For IntelliJ there is only an
  instruction in the README, no files in `.idea/`.
- The Liquibase changelog stays in YAML. The "properties, not YAML" rule is only about Spring configuration.
- springdoc comes from Initializr (`springdoc-openapi`), so its version always matches Boot.

## 7. Left to the builder

- The exact wording of SKILL.md and the references.
- The content of the example, as long as it is minimal and passes checkstyle and the tests.
- The Checkstyle and springdoc versions, as long as they support the `checkstyle.xml` modules and the Boot
  version.
- bash or plain `curl` + `unzip` in `initializr.sh`.
- How the skill is verified: test projects in the main combinations.

## 8. Later changes

- Step 1 asks the options as clickable questions (the harness's structured question tool), with a text
  fallback. name and package are asked too, with computed defaults.
- Liquibase changelogs are XML, not YAML; `spring.liquibase.change-log` points Boot to the XML master.
- `AGENTS.md` now holds the Git commit and Lombok rules.
- Generated projects get team entries in `.gitignore`; the shared `.vscode/` settings are no longer ignored.
- All plugin documentation is in English.
- Generated projects get a `README.md` (rendered from `assets/README.md.tmpl`) that describes the chosen
  options, how to build and run, the API and the structure. It never mentions AI tooling.
- Every code review of a generated project includes an OWASP review (Top 10:2025 and API Security
  Top 10:2023): a rule in `AGENTS.md`, the checklist `docs/security/owasp-checklist.md` and the project skill
  `owasp-review` (`.agents/skills/`, linked from `.claude/skills/`). The first build gets the same review.
- New option CI (default yes, `--no-ci`): `.github/workflows/ci.yml` runs `./mvnw -B verify` with the
  project's Java on every push to `main` and every pull request, with read-only permissions.
- Non-embedded databases with Docker Compose support (PostgreSQL, MySQL, MariaDB, SQL Server, Oracle) get
  Initializr's `docker-compose` dependency and `compose.yaml`: `./mvnw spring-boot:run` starts the database.
  Db2 keeps `spring-boot:test-run` (Testcontainers), because Spring Boot has no Compose support for it.
- New option Observability (default no, `--observability yes`): Prometheus metrics, OpenTelemetry traces and
  the Grafana LGTM stack in `compose.yaml` for local runs. It is removed from `TestcontainersConfiguration`
  (a 3.8 GB image that would start in every test run). Step 1 asks it with Spring Modulith as "Features".
- New option Spring Security (default no, `--security yes`): OAuth2 resource server with JWT bearer tokens.
  `apply-assets.sh` sets `issuer-uri` and `audiences`, adds Keycloak 26.8.2 to `compose.yaml` and a realm
  with a client, an audience mapper and a test user. The agent writes `SecurityConfig`, the OpenAPI bearer
  scheme and MockMvc tests with `jwt()` from `references/security.md`.
- New option build tool (`--build maven|gradle`, default `maven`): Gradle uses the Kotlin DSL. `apply-assets.sh`
  finds the build file itself, adds checkstyle to `build.gradle.kts` (main sources only, `maxWarnings = 0`) and
  fills the build commands into `AGENTS.md`, `README.md` and the CI workflow.
- MariaDB, SQL Server, Oracle and Db2 tested with JPA. SQL Server and Db2 get
  `src/test/resources/container-license-acceptance.txt` (the user's decision: always accepted); Db2 gets a
  Testcontainers Db2 container (Initializr writes none); Db2 stores UUIDs as `CHAR`, SQL Server stores `Instant`
  as `TIMESTAMP` in UTC.
- OpenAPI became an option (default yes, `--openapi no` leaves springdoc out). With it, `apply-assets.sh` writes
  `OpenApiConfig` (and a test) in `infrastructure/config/` or `config/`: the title, and the API description read
  at startup from `src/main/resources/openapi-readme.md` (Markdown) when the file exists, otherwise a short
  default text. With Spring Security it also declares the bearer scheme. `AGENTS.md` asks for Markdown in
  `@Operation` and `@Schema` descriptions.
- Keycloak became a separate option (default no, `--keycloak yes`, only with Spring Security). Without it the
  issuer is `${OAUTH2_ISSUER_URI}` (the application does not start without it) and tests get a placeholder
  issuer in `src/test/resources/config/application.properties`; there is no Compose service or realm.
- Every project runs requests on virtual threads (`spring.threads.virtual.enabled=true`), with no option.
- Names with quotes or `&` are XML-escaped in `pom.xml`; `apply-assets.sh` decodes them for `README.md` and the
  OpenAPI title.
- New option error handling (default yes, `--error-handling no`): error-handling-spring-boot-starter 5.2.0
  (Initializr does not offer it; `apply-assets.sh` adds it to the build) with `use-problem-detail-format`, so
  errors stay ProblemDetail. Spring's `spring.mvc.problemdetails.enabled` is then left out: both on, Spring's
  handler answers validation errors first and the field errors are lost. `ErrorHandlingConfig` (written by the
  script) hides 5xx details and, with Spring Security, writes 401/403 as ProblemDetail through the starter's
  `UnauthorizedEntryPoint` and `ApiErrorResponseAccessDeniedHandler`. Step 1 now asks data access and CQRS in
  one question, to make room for an "API" question (OpenAPI, error handling).
- The starter version is not pinned: `apply-assets.sh` reads the "Spring Boot compatibility" table of the
  starter's `README.adoc` and takes the newest stable version listed for the project's Spring Boot minor
  (`scripts/lib/error_handling.sh`, tested offline with a copy of the table). A minor that is not listed yet
  gets the version of the nearest older one, with a warning; if the table cannot be read, 5.2.0.
- Errors before a controller is found (unknown path, 405, 406, 415) skip the starter, whose advice is limited
  to `@RestController` handlers. `NoHandlerErrorAdvice` (written by the script, lowest precedence) gives them
  the starter's codes and ProblemDetail format.
- Container images are pinned: Initializr writes `:latest` in `compose.yaml` and `TestcontainersConfiguration`;
  `apply-assets.sh` replaces it with a major or LTS tag (`PINNED_IMAGES` in `scripts/lib/options.sh`:
  `postgres:19`, `mysql:9.7`, `mariadb:12.3`, `mssql/server:2025-latest`, `oracle-free:23`,
  `otel-lgtm:0.41.2`), before the licence file is written.
- The repo's CI runs the suite on Ubuntu, macOS (bash 3.2, BSD tools) and Windows (Git Bash, native
  symlinks through `MSYS=winsymlinks:nativestrict`). `.gitattributes` keeps LF in a Windows clone. Database
  builds need Docker with Linux containers (`linux_docker` in `tests/lib.sh`), so they run on Ubuntu only.
- The repo is a Claude Code plugin and its own marketplace (`pbaris`): `.claude-plugin/plugin.json` and
  `marketplace.json` with `"source": "./"`. No `version`, so every pushed commit is an update (the commit SHA
  is the version). `LICENSE` holds the MIT text that `SKILL.md` declares. `install.sh` stays for other agents.
  The README's installation is split per operating system, then per way of installing.
- The marketplace moved to its own repo, `pbaris/claude-plugins` (marketplace name `pbaris`), so it can list
  more plugins. Its entry points here with `"source": {"source": "github", "repo": "pbaris/spring-rest-scaffold"}`.
  This repo keeps only `.claude-plugin/plugin.json`.
- OpenAPI page: `--openapi-ui swagger|scalar|both` (default `swagger`). Initializr adds the Swagger UI starter;
  `apply-assets.sh` replaces it with `springdoc-openapi-starter-webmvc-scalar` (same version) or adds that next
  to it. README, `AGENTS.md` and `security.md` name the chosen pages (`/swagger-ui.html`, `/scalar`).
- The README is for users: quick start, what you get, requirements per OS, options. How the skill works and
  the tests are in `CONTRIBUTING.md`; the files of a generated project in `docs/generated-project.md`.
- The target directory and the name are fixed (current folder if empty, otherwise `./<artifactId>`; name =
  artifactId); they are never asked. "Change" in Project or Versions opens one more structured question call,
  one question per value, instead of a plain-text request in the chat.
