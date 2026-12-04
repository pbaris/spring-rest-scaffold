# spring-rest-scaffold

An **Agent Skill** that sets up a new Spring Boot 4 REST API with my own standards.
It works in Claude Code, OpenCode, Codex and any tool that follows the [Agent Skills spec](https://agentskills.io).

You tell the agent "create a new Spring Boot REST API". The agent:

1. asks for the options (database, Modulith, architecture, CQRS, …), as clickable choices where the tool supports them
2. downloads the base project from [start.spring.io](https://start.spring.io)
3. puts the rules in the project root (`AGENTS.md`, `checkstyle.xml`, `.editorconfig`, `lombok.config`, `.gitignore`)
4. writes the structure and a small example with tests
5. runs `./mvnw verify` and makes the first commit

## Installation

Two parts: the tools the skill needs on your computer (once, per operating system), then the skill itself
(a Claude Code plugin, or `install.sh` for other agents).

### 1. Tools

Every system needs:

| Tool | Needed for |
|---|---|
| `bash`, `curl`, `unzip`, `jq`, `git` | the scripts of the skill |
| JDK 25 or newer | building the generated project (`JAVA_HOME` may point to it; the system `java` can be older) |
| Docker | only for databases that are not embedded (tests run them with Testcontainers, `spring-boot:run` with Docker Compose) |
| Network access to start.spring.io | downloading the base project |

The skill checks them itself before it starts and says what is missing.

#### Linux

```bash
sudo apt install curl unzip jq git      # Debian, Ubuntu
```

```bash
sudo dnf install curl unzip jq git      # Fedora
```

JDK 25: from your distribution or [SDKMAN!](https://sdkman.io) (`sdk install java 25-tem`). Docker: Docker
Engine or Docker Desktop.

#### macOS

`bash`, `curl`, `unzip` and `git` come with the system (`git` with the Xcode command line tools:
`xcode-select --install`). Recent macOS versions have `jq` too; if `jq --version` fails:

```bash
brew install jq
```

JDK 25: [SDKMAN!](https://sdkman.io) or `brew install openjdk@25`. Docker: Docker Desktop, or any engine that
runs Linux containers (Colima, OrbStack).

#### Windows

The scripts are bash: they run in Git Bash, not in PowerShell or cmd. Claude Code on Windows runs its
commands in Git Bash too.

1. Install [Git for Windows](https://gitforwindows.org/): it brings Git Bash, `git` and `curl`.
2. Install `jq`, which Git for Windows does not have (in PowerShell):

   ```powershell
   winget install jqlang.jq
   ```

3. Install a JDK 25 and set `JAVA_HOME` to it.
4. Turn on Developer Mode (Settings → System → For developers). Without it Windows lets only administrators
   make symlinks.
5. Make `ln -s` in Git Bash create real symlinks. Without this setting it silently makes a copy. The skill
   makes a link in every generated project, and `install.sh` makes links too. In PowerShell:

   ```powershell
   setx MSYS winsymlinks:nativestrict
   ```

6. Open a new Git Bash window, so it sees the new tools and settings.

Docker Desktop must run Linux containers (its default). WSL works too: there everything is as on Linux, but
the agent must also run inside WSL.

### 2. Install the skill

#### Claude Code: as a plugin

The plugin is listed in the `pbaris` marketplace ([pbaris/claude-plugins](https://github.com/pbaris/claude-plugins)).
The same commands work on Linux, macOS and Windows:

```bash
claude plugin marketplace add pbaris/claude-plugins
```

```bash
claude plugin install spring-rest-scaffold@pbaris
```

Or inside a Claude Code session (2.1.275 or later), in one step:

```
/plugin install spring-rest-scaffold --marketplace pbaris/claude-plugins
```

Start a **new** session (a running session does not see new skills) in an empty folder and ask: "create a new
Spring Boot REST API". The command `/spring-rest-scaffold:spring-rest-scaffold` starts it too.

Update (Claude Code does not update plugins of your own marketplaces by itself):

```bash
claude plugin marketplace update pbaris
```

```bash
claude plugin update spring-rest-scaffold@pbaris
```

Uninstall:

```bash
claude plugin uninstall spring-rest-scaffold@pbaris
```

#### OpenCode, Codex and other agents: `install.sh`

`install.sh` links the skill from a clone into each tool's skills folder, so every `git pull` applies at
once. It suits Claude Code too, if you work on the skill itself. On Windows run it in Git Bash.

Clone it to a folder you keep. The installation links to this folder, so do not delete or move it afterwards.

```bash
git clone https://github.com/pbaris/spring-rest-scaffold.git
cd spring-rest-scaffold
./install.sh
```

It creates a symlink named `spring-rest-scaffold` in each folder below, pointing to `skills/spring-rest-scaffold`
in the clone:

| Folder | Read by |
|---|---|
| `~/.claude/skills/` | Claude Code, OpenCode |
| `~/.agents/skills/` | OpenCode, Codex |

On Windows `~` is your user folder (`C:\Users\<name>`). It never overwrites anything: if a real folder with
that name already exists, it prints `skip` and leaves it. For another folder use `./install.sh --target <dir>`
(repeat `--target` for more than one).

> For Codex, the `~/.agents/skills` folder comes from OpenAI's "Build skills" page and has not been tried in
> practice yet.

Check that both point to the clone, then start a new session of your agent:

```bash
ls -l ~/.claude/skills/spring-rest-scaffold ~/.agents/skills/spring-rest-scaffold
```

Update with `git pull` in the clone; there is no need to install again.

Uninstall or move the clone:

```bash
./install.sh --uninstall
```

It removes only the symlinks that point to this clone. To move the clone, run `./install.sh --uninstall`
before moving it and `./install.sh` from the new location. If you already moved it, the old links are broken
and `./install.sh` skips them; delete them first:

```bash
rm ~/.claude/skills/spring-rest-scaffold ~/.agents/skills/spring-rest-scaffold
./install.sh
```

## Options

The agent asks for these when it starts. Every option can be changed; the default is used when you just accept.

| Option | Values | Default | Notes |
|---|---|---|---|
| Target directory | a folder | the current folder if empty, otherwise `./<artifactId>` | must be empty or missing |
| groupId | free text | `com.example` | |
| artifactId | lowercase letters, digits, hyphens | asked | |
| name | free text | = artifactId | |
| package | Java package | groupId + artifactId, without hyphens, lowercase | |
| Spring Boot | the versions start.spring.io offers | latest stable 4.x | |
| Java | 25 or newer | `25` | the JDK used for the build must be at least this |
| Build tool | `maven`, `gradle` | `maven` | `gradle` means the Kotlin DSL (`build.gradle.kts`); commands, checkstyle and CI follow the choice |
| Database | `none`, `postgresql`, `mysql`, `mariadb`, `sqlserver`, `oracle`, `db2`, `h2`, `hsql`, `derby` | `none` | non-embedded databases need Docker for tests; Liquibase is added with any database |
| Data access | `jpa`, `jdbc` | `jpa` | only with a database |
| Spring Modulith | yes / no | no | |
| Architecture | `clean`, `layered` | `clean` | with Modulith it applies inside each module |
| CQRS | yes / no | no | only with a database |
| Spring Security | yes / no | no | OAuth2 resource server (JWT bearer tokens) |
| Keycloak | yes / no | no | only with Spring Security: a local Keycloak with a test realm and user through Docker Compose; without it the issuer comes from `OAUTH2_ISSUER_URI` |
| Error handling | yes / no | yes | API errors through [error-handling-spring-boot-starter](https://github.com/wimdeblauwe/error-handling-spring-boot-starter) as ProblemDetail, 5xx details hidden, 401/403 in the same format; the version follows the starter's compatibility table for your Spring Boot; without it Spring's own ProblemDetail |
| OpenAPI | yes / no | yes | springdoc-openapi and Swagger UI; the API description is read from `src/main/resources/openapi-readme.md` (Markdown) when the file exists |
| Observability | yes / no | no | Prometheus metrics at `/actuator/prometheus`, OpenTelemetry traces, Grafana at `localhost:3000` through Docker Compose |
| `.editorconfig` | yes / no | yes | |
| Checkstyle | yes / no | yes | `checkstyle.xml` in the root, checked by `./mvnw verify` or `./gradlew build` |
| OpenWiki | yes / no | yes | `openwiki/INSTRUCTIONS.md` and `.openwikiignore` for the project docs |
| CI | yes / no | yes | GitHub Actions workflow that runs `./mvnw -B verify` on every push to `main` and every pull request |

Always included: Spring Web, Actuator, Validation, Lombok, and virtual threads for requests
(`spring.threads.virtual.enabled=true`).

You can also give the options in your request, and the agent asks only for the rest, e.g.
"create a Spring Boot REST API, artifactId orders, postgresql with jdbc, layered, CQRS".

## How a skill works

A skill is just a folder with a `SKILL.md`. The agent does not read everything up front. Loading happens in
three levels (*progressive disclosure*):

1. **Frontmatter** (`name`, `description`): always loaded, in every session. From the `description` the agent
   decides **when** to use the skill, so it must say what the skill does and when.
2. **Body of `SKILL.md`**: loaded only when the skill is activated. It holds the step-by-step flow.
3. **Files next to it**: read only when `SKILL.md` says so.

The files next to `SKILL.md` are split into three folders, by **who** does the work:

| Folder | Contents | Why |
|---|---|---|
| `scripts/` | bash scripts: options → dependencies, Initializr download, rule files, checkstyle in the pom | Whatever must **always come out the same** is not left to the agent's judgement. The scripts have tests. |
| `references/` | guides for architecture, persistence, Modulith, CQRS, code style | Whatever needs **judgement** the agent writes, with these as a guide. It reads only the ones that apply, to keep its context small. |
| `assets/` | files copied as they are: `checkstyle.xml`, `.editorconfig`, `lombok.config`, `.gitignore` entries, templates | The rules stay **in the project** and keep applying after setup. |

For portability, the frontmatter has only the fields of the shared spec (`name`, `description`, `license`,
`compatibility`, `metadata`). Claude Code-only fields (e.g. `allowed-tools`) would break other tools.
`tests/validate-skill.sh` checks this.

## What stays in the generated project

| File (root) | Read by |
|---|---|
| `README.md` | people: the chosen options, how to build and run, API, structure (nothing about AI tooling) |
| `AGENTS.md` | every agent: architecture, code style, Lombok, Git commits, security review, database, documentation style |
| `docs/security/owasp-checklist.md` | people and agents: OWASP Top 10:2025 and API Security Top 10:2023, checked in every code review |
| `.agents/skills/owasp-review/` | OpenCode, Codex; `.claude/skills/owasp-review` links to it for Claude Code |
| `CLAUDE.md` | Claude Code; it holds only `@AGENTS.md` |
| `checkstyle.xml` | Maven or Gradle (breaks the build), IntelliJ (CheckStyle-IDEA), VS Code (Checkstyle for Java) |
| `.editorconfig` | IntelliJ (built in), VS Code (EditorConfig extension) |
| `lombok.config` | the Lombok compiler |
| `.gitignore` | Git: personal settings, secrets, logs and build output stay local; rules and docs are shared |
| `keycloak/<artifactId>-realm.json` | Keycloak (with the Keycloak option): local realm, client and test user, imported at start |
| `src/main/resources/openapi-readme.md` | you write it (optional, with OpenAPI): the API description in Markdown, shown in Swagger UI |
| `compose.yaml` | Docker Compose: `./mvnw spring-boot:run` starts the database (non-embedded databases, except Db2) |
| `.vscode/` | shared settings and recommended extensions for VS Code |
| `.github/workflows/ci.yml` | GitHub Actions: `./mvnw -B verify` on every push to `main` and every pull request |
| `openwiki/INSTRUCTIONS.md` | [OpenWiki](https://docs.langchain.com/oss/openwiki/overview): short (caveman) documentation style |

### What goes into Git

The project is meant for teams, so the `.gitignore` separates shared files from personal ones:

| In Git | Ignored |
|---|---|
| `AGENTS.md`, `CLAUDE.md`, `checkstyle.xml`, `.editorconfig`, `lombok.config` | `target/` or `build/` and `.gradle/`, `HELP.md`, `.idea/`, logs, OS files |
| `.vscode/settings.json`, `.vscode/extensions.json` | the rest of `.vscode/` (launch configs, personal settings) |
| `openwiki/` with `.claims/`, `.page-manifest.json`, `.last-update.json` | `openwiki/.run.json` (checkpoint of a running generation) |
| `.claude/` and `.agents/` (shared agent settings and project skills) | `.claude/settings.local.json`, `CLAUDE.local.md`, `.superpowers/` |
| `.env.example` | `.env`, `.env.*`, `application-local.properties` |

Project skills (`.claude/skills/`, `.agents/skills/`) are shared on purpose: the whole team gets the same
agent behaviour. OpenWiki's docs are generated, but they are the team's documentation and are reviewed in pull
requests, so they are committed. OpenWiki keeps API keys in `~/.openwiki/.env`, outside the project.

## Adding a new option

Example: an option "Flyway instead of Liquibase".

1. `tests/test_options.sh`: write the test for the new dependencies and rules first.
2. `skills/spring-rest-scaffold/scripts/lib/options.sh`: `validate_options` and `deps_for`.
3. `scripts/initializr.sh` and `scripts/apply-assets.sh`: the new flag.
4. `assets/AGENTS.md.tmpl`: a `<!-- if:flyway -->…<!-- endif:flyway -->` block if the rules change.
5. `SKILL.md` (step 1 and the commands) and `references/options.md`; `tests/test_options_exposed.sh` fails if a
   flag is missing from either.
6. `tests/run.sh`.

## Tests

```bash
tests/run.sh --offline     # fast, no network
tests/run.sh               # everything: downloads projects and runs Maven and Gradle
```

The network tests need JDK 25: set `JAVA25_HOME`, otherwise it is found through sdkman. The builds with a
database also need Docker with Linux containers (Testcontainers); without it they are skipped with a note.

GitHub Actions (`.github/workflows/tests.yml`) runs the whole suite on every push to `main` and every pull
request, with JDK 25, on Ubuntu, macOS and Windows (Git Bash). Only the Ubuntu runner has Docker with Linux
containers, so the database builds run there only. It can also be started by hand from the Actions tab.
`tests/test_references.sh` checks that every Java example in the references passes checkstyle, because the
agent copies them. `tests/test_english.sh` keeps the repo in English.
