# spring-rest-scaffold

Create a new Spring Boot 4 REST API by asking your AI agent for one.

```
> create a new Spring Boot REST API
```

The agent asks a few questions (database, architecture, security, …), builds the project, runs its tests
and makes the first commit. You get a project that builds, has a small example with tests, and keeps the
same rules for everyone who works on it later, people and agents.

Works in Claude Code, OpenCode, Codex and any agent that supports [Agent Skills](https://agentskills.io),
on Linux, macOS and Windows.

## Quick start (Claude Code)

```bash
claude plugin marketplace add pbaris/claude-plugins
```

```bash
claude plugin install spring-rest-scaffold@pbaris
```

Then open a **new** Claude Code session in an empty folder and ask: "create a new Spring Boot REST API".

Before that, check that you have the [requirements](#requirements).

## What you get

- A Spring Boot 4 project from [start.spring.io](https://start.spring.io), Maven or Gradle.
- Clean Architecture or layered, with optional Spring Modulith and CQRS.
- Optional database with Liquibase, and tests with Testcontainers.
- Optional OAuth2 security, OpenAPI with Swagger UI and/or Scalar, ProblemDetail errors, metrics and traces.
- Checkstyle, `.editorconfig` and Lombok settings, enforced by the build.
- `AGENTS.md` with the project rules (architecture, CQRS, Lombok, code style, commits), so every agent keeps
  to them later too.
- A GitHub Actions workflow and a README for the team.

The full list of files is in [docs/generated-project.md](docs/generated-project.md).

## Requirements

| Tool | Why |
|---|---|
| `bash`, `curl`, `unzip`, `jq`, `git` | the skill's scripts |
| JDK 25 or newer | to build the project |
| Docker | only for databases that are not embedded (PostgreSQL, MySQL, …) |

The skill checks these before it starts and tells you what is missing.

<details>
<summary><b>Linux</b></summary>

```bash
sudo apt install curl unzip jq git      # Debian, Ubuntu
```

```bash
sudo dnf install curl unzip jq git      # Fedora
```

JDK 25: from your distribution or [SDKMAN!](https://sdkman.io) (`sdk install java 25-tem`).

</details>

<details>
<summary><b>macOS</b></summary>

Most tools come with the system. If `git` is missing run `xcode-select --install`; if `jq` is missing:

```bash
brew install jq
```

JDK 25: [SDKMAN!](https://sdkman.io) or `brew install openjdk@25`. Docker: Docker Desktop, Colima or OrbStack.

</details>

<details>
<summary><b>Windows</b></summary>

The scripts run in Git Bash (Claude Code uses Git Bash on Windows too).

1. Install [Git for Windows](https://gitforwindows.org/).
2. Install `jq` in PowerShell:

   ```powershell
   winget install jqlang.jq
   ```

3. Install JDK 25 and set `JAVA_HOME` to it.
4. Turn on Developer Mode (Settings → System → For developers), so you can create symlinks.
5. Make Git Bash create real symlinks, in PowerShell:

   ```powershell
   setx MSYS winsymlinks:nativestrict
   ```

6. Open a new Git Bash window.

Docker Desktop must run Linux containers (the default). WSL also works, if the agent runs inside WSL too.

</details>

## Usage

### Create a project

Ask in plain words. You can give some options up front, and the agent asks only for the rest:

```
> create a Spring Boot REST API, artifactId orders, postgresql with jdbc, layered, CQRS
```

In Claude Code you can also start it with `/spring-rest-scaffold:spring-rest-scaffold`.

### Work in the project

The project's own `README.md` has the details. The things you will use most:

| Task | How |
|---|---|
| Build and test | `./mvnw verify` (Gradle: `./gradlew build`). Checkstyle runs too and fails the build on a violation. |
| Run | `./mvnw spring-boot:run` (Gradle: `./gradlew bootRun`). A database in `compose.yaml` starts with it (needs Docker). |
| Describe the API | Write `src/main/resources/openapi-readme.md` in Markdown: what the API is for, authentication, errors. It becomes the description at the top of Swagger UI or Scalar after a restart. |
| Document an endpoint | `@Tag` on the controller, `@Operation(summary, description)` on each method, `@Schema(description)` on request and response records. Markdown works in all of them. |
| Open the API docs | Swagger UI: http://localhost:8080/swagger-ui.html, Scalar: http://localhost:8080/scalar, OpenAPI JSON: http://localhost:8080/v3/api-docs |
| Change the database | Add a Liquibase changeset under `src/main/resources/db/changelog/changes/` and include it from `db.changelog-master.xml`. Never edit an applied one. |
| Return an error | Throw your own exception with `@ResponseStatus`, e.g. `NoteNotFoundException`. It comes back as ProblemDetail. |
| Keep local settings | Put them in `application-local.properties` or `.env`. Both are git-ignored. |
| Get a token (Keycloak) | `compose.yaml` starts Keycloak with the test user `user` / `password`. The project README has the `curl` command. |
| Work with an agent | Agents read `AGENTS.md` (Claude Code through `CLAUDE.md`), so new code follows the same architecture, CQRS, Lombok and style rules. Ask "review my changes" for a review with the OWASP checklist. |

Some rows apply only with their option (database, OpenAPI, Spring Security with Keycloak).

## Options

Accept the default or pick another value. "Change" asks for each value in its own question.

| Option | Values | Default |
|---|---|---|
| Target directory | fixed | the current folder if empty, otherwise `./<artifactId>` |
| groupId | text | `com.example` |
| artifactId | lowercase letters, digits, hyphens | asked |
| name | fixed | = artifactId |
| package | Java package | from groupId and artifactId |
| Spring Boot | 4.x versions | latest stable |
| Java | 25 or newer | `25` |
| Build tool | `maven`, `gradle` (Kotlin DSL) | `maven` |
| Database | `none`, `postgresql`, `mysql`, `mariadb`, `sqlserver`, `oracle`, `db2`, `h2`, `hsql`, `derby` | `none` |
| Data access | `jpa`, `jdbc` (with a database) | `jpa` |
| Spring Modulith | yes / no | no |
| Architecture | `clean`, `layered` | `clean` |
| CQRS | yes / no (with a database) | no |
| Spring Security | yes / no: OAuth2 resource server with JWT | no |
| Keycloak | yes / no: local Keycloak with a test user (with Spring Security) | no |
| Error handling | yes / no: errors as ProblemDetail | yes |
| OpenAPI | yes / no | yes |
| OpenAPI page | Swagger UI, Scalar or both | Swagger UI |
| Observability | yes / no: Prometheus metrics, OpenTelemetry traces, Grafana | no |
| `.editorconfig` | yes / no | yes |
| Checkstyle | yes / no | yes |
| OpenWiki | yes / no: project docs with [OpenWiki](https://docs.langchain.com/oss/openwiki/overview) | yes |
| CI | yes / no: GitHub Actions | yes |

Always included: Spring Web, Actuator, Validation, Lombok and virtual threads.

## Update and uninstall (Claude Code)

```bash
claude plugin marketplace update pbaris
```

```bash
claude plugin update spring-rest-scaffold@pbaris
```

```bash
claude plugin uninstall spring-rest-scaffold@pbaris
```

## Other agents (OpenCode, Codex, …)

Clone the repository to a folder you keep, then run `install.sh` (in Git Bash on Windows):

```bash
git clone https://github.com/pbaris/spring-rest-scaffold.git
cd spring-rest-scaffold
./install.sh
```

It links the skill into `~/.claude/skills/` and `~/.agents/skills/`, which OpenCode, Codex and Claude Code
read. Start a new session of your agent afterwards.

- Update: `git pull` in the clone.
- Uninstall: `./install.sh --uninstall`.
- Another folder: `./install.sh --target <dir>`.

Do not move or delete the clone: the links point to it. To move it, uninstall first, move it, then run
`./install.sh` again.

## Contributing

How the skill works, how to add an option and how to run the tests: [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
