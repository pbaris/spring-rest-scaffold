# spring-rest-scaffold Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A portable Agent Skill (`spring-rest-scaffold`) that sets up a new Spring Boot 4 REST API with the user's standards, and keeps the rules inside the project for the IDE, Maven and agents.

**Architecture:** The deterministic work is done by bash scripts inside the skill:
- options → dependencies
- download from start.spring.io
- copying the assets
- rendering `AGENTS.md`
- injecting checkstyle into `pom.xml`
- tabs → spaces

The agent, guided by `SKILL.md` and the `references/`, asks the questions, writes the package structure and the example, and runs `./mvnw verify`.

**Tech Stack:** bash, curl, unzip, jq, Spring Initializr API, Maven, Checkstyle, Testcontainers, Agent Skills spec.

**Spec:** `docs/specs/2026-12-02-spring-rest-scaffold-design.md`

> This plan is the record of the first implementation. Later changes (XML changelogs, Git and Lombok rules,
> clickable questions, team `.gitignore`) are listed in section 8 of the spec.

## Global Constraints

- Skill name: `spring-rest-scaffold`, folder `skills/spring-rest-scaffold/`.
- `SKILL.md` frontmatter: only `name`, `description` (≤1024 characters), `license`, `compatibility`, `metadata`.
- `SKILL.md` < 500 lines. Every file reference is one level deep (`references/x.md`, `assets/x`, `scripts/x.sh`).
- Defaults: Boot = latest stable `4.x` from the metadata (today `4.2.0`), Java = `25`, `type=maven-project`, `language=java`.
- Always-included dependencies: `web,actuator,validation,lombok,springdoc-openapi`.
- Databases: `none` (default), `postgresql`, `mysql`, `mariadb`, `sqlserver`, `oracle`, `db2`, `h2`, `hsql`, `derby`. No `sqlite`.
- With a database: + driver id, + `data-jpa` or `data-jdbc` (default `jpa`), + `liquibase`. For non-embedded databases: + `testcontainers`. Embedded = `h2`, `hsql`, `derby`.
- Modulith: + `modulith`.
- CQRS with database `none` is not allowed. With Modulith the architecture is applied inside each module.
- Spring configuration only in `application.properties`. The Liquibase changelog in YAML (`db/changelog/db.changelog-master.yaml`).
- `.editorconfig`, `checkstyle.xml`, `lombok.config`, `AGENTS.md`, `CLAUDE.md` go in the **root** of the generated project. The first three are exact copies of the user's files (`/home/panos/Desktop/temp/srs/`).
- Checkstyle in Maven: `configLocation=${project.basedir}/checkstyle.xml`, phase `validate`, `failOnViolation=true`, `includeTestSourceDirectory=false` (our own decision: tests need no Javadoc).
- Rules for commits and Lombok: empty `## Git commits` and `## Lombok` sections in `AGENTS.md`.
- No script deletes or replaces anything it did not create itself.

## Review Focus

1. **The system JDK is older than the one asked for** (here: `java` 21, 25 asked). Expected: the environment check stops with a clear message that says how to set `JAVA_HOME`. It must not get as far as an obscure Maven error. *(Task 7: `check-env` test)*
2. **A container database without Docker.** Expected: the environment check says so before the build and the agent does not present it as success. *(Task 7)*
3. **The target directory already exists and is not empty.** Expected: `initializr.sh` refuses and writes nothing. *(Task 3)*
4. **start.spring.io does not answer or rejects the combination** (HTTP 400, e.g. a Boot version without the requested Java). Expected: exit ≠ 0 with the Initializr's message, no half project. *(Task 3)*
5. **`apply-assets.sh` runs a second time on the same project.** Expected: idempotent, i.e. no second checkstyle plugin in `pom.xml` and no duplicated Javadoc. *(Task 4)*

---

## File Structure

```
spring-rest-scaffold/
├── .gitignore
├── README.md                                   ← Task 9
├── install.sh                                  ← Task 8
├── tests/
│   ├── lib.sh                                  ← assert helpers (Task 1)
│   ├── run.sh                                  ← runs every test_*.sh (Task 1)
│   ├── fixtures/metadata.json                  ← saved Initializr metadata (Task 2)
│   ├── test_validate_skill.sh                  ← Task 1
│   ├── test_options.sh                         ← Task 2
│   ├── test_initializr.sh                      ← Task 3 (network)
│   ├── test_template.sh                        ← Task 4
│   ├── test_apply_assets.sh                    ← Task 4 (network + Maven)
│   ├── test_check_env.sh                       ← Task 7
│   ├── test_install.sh                         ← Task 8
│   └── validate-skill.sh                       ← spec validator (Task 1)
├── docs/e2e/RESULTS.md                         ← Task 10
└── skills/spring-rest-scaffold/
    ├── SKILL.md                                ← stub in Task 1, complete in Task 7
    ├── scripts/
    │   ├── lib/options.sh                      ← Task 2
    │   ├── lib/template.sh                     ← Task 4
    │   ├── initializr.sh                       ← Task 3
    │   ├── apply-assets.sh                     ← Task 4
    │   └── check-env.sh                        ← Task 7
    ├── references/                             ← Task 6
    └── assets/
        ├── editorconfig, checkstyle.xml, lombok.config   ← Task 1 (copies)
        ├── pom/checkstyle-plugin.xml           ← Task 4
        ├── vscode/settings.json, vscode/extensions.json  ← Task 4
        ├── AGENTS.md.tmpl                      ← Task 5
        ├── CLAUDE.md                           ← Task 4
        ├── openwiki/INSTRUCTIONS.md            ← Task 5
        └── openwikiignore                      ← Task 5
```

---

### Task 1: Repo, test harness and skill validator

**Files:**
- Create: `.gitignore`, `tests/lib.sh`, `tests/run.sh`, `tests/validate-skill.sh`, `tests/test_validate_skill.sh`
- Create: `skills/spring-rest-scaffold/SKILL.md` (stub), `assets/editorconfig`, `assets/checkstyle.xml`, `assets/lombok.config`

**Interfaces:**
- Produces: `tests/lib.sh` with `assert_eq EXPECTED ACTUAL MSG`, `assert_file PATH`, `assert_no_file PATH`, `assert_contains FILE PATTERN`, `assert_not_contains FILE PATTERN`, `assert_fails CMD...`. All return ≠0 and print `FAIL: MSG`.
- Produces: `tests/run.sh [--offline]`. Runs every `tests/test_*.sh`. With `--offline` it skips the files that have the line `# requires: network`. Prints `N passed, M failed` and returns ≠0 on any failure.
- Produces: `tests/validate-skill.sh SKILL_DIR`. Returns 0 if the skill is valid, otherwise prints every violation.

- [ ] **Step 1:** `git init`, `.gitignore` (`/tmp/`, `*.zip`, `.idea/`, `.vscode/` only at the repo root). Copy `/home/panos/Desktop/temp/srs/{.editorconfig,checkstyle.xml,lombok.config}` as they are into `skills/spring-rest-scaffold/assets/` (`.editorconfig` becomes `editorconfig`). Check with `cmp` that they are identical.
- [ ] **Step 2: Write the failing test** `tests/test_validate_skill.sh`. It creates temporary skills in `mktemp -d` and checks:
  - valid skill (`name: good-skill`, folder `good-skill`) → exit 0
  - `name` different from the folder → fail
  - `name` with capitals or `--` → fail
  - `description` of 1025 characters → fail
  - frontmatter with `allowed-tools` or `model` → fail (not portable)
  - `SKILL.md` with 500 lines → fail
  - a `references/missing.md` reference in the body → fail
  - the real `skills/spring-rest-scaffold` → exit 0
- [ ] **Step 3:** Run `bash tests/run.sh --offline`. Expected FAIL, because `validate-skill.sh` does not exist yet.
- [ ] **Step 4:** Implement `tests/lib.sh`, `tests/run.sh` and `tests/validate-skill.sh`. The validator:
  - reads the frontmatter between the first `---` lines
  - checks the name with the regex `^[a-z0-9]+(-[a-z0-9]+)*$` and length 1–64
  - allows only the keys `name|description|license|compatibility|metadata`
  - checks `wc -l` < 500
  - finds every `(references|assets|scripts)/[A-Za-z0-9._/-]+` in the body and checks that it exists

  Also write a stub `SKILL.md` with a valid frontmatter and one line of body.
- [ ] **Step 5:** Run `bash tests/run.sh --offline`. Expected `1 passed, 0 failed`.
- [ ] **Step 6: Commit** `chore: bootstrap repo, test harness and skill validator`

---

### Task 2: Options → dependencies (`lib/options.sh`)

**Files:**
- Create: `skills/spring-rest-scaffold/scripts/lib/options.sh`, `tests/test_options.sh`, `tests/fixtures/metadata.json`

**Interfaces:**
- Produces (sourced functions, no side effects):
  - `validate_options DB ACCESS ARCH CQRS MODULITH`: 0, or ≠0 with a message on stderr. Values: DB from the Global Constraints, ACCESS `jpa|jdbc|none`, ARCH `layered|clean`, CQRS `yes|no`, MODULITH `yes|no`. With DB=`none`, ACCESS must be `none`.
  - `is_embedded DB`: 0 for `h2|hsql|derby`.
  - `deps_for DB ACCESS MODULITH`: prints a comma list in the order below.
  - `latest_boot4 METADATA_JSON_FILE`: prints the first id in `.bootVersion.values` that starts with `4.` and does not contain `SNAPSHOT|M[0-9]|RC`.

- [ ] **Step 1:** `curl -s -H 'Accept: application/vnd.initializr.v2.3+json' https://start.spring.io/metadata/client > tests/fixtures/metadata.json`
- [ ] **Step 2: Failing test** `tests/test_options.sh`:
  ```bash
  assert_eq "web,actuator,validation,lombok,springdoc-openapi" "$(deps_for none none no)" "no db"
  assert_eq "web,actuator,validation,lombok,springdoc-openapi,postgresql,data-jpa,liquibase,testcontainers" "$(deps_for postgresql jpa no)" "postgres jpa"
  assert_eq "web,actuator,validation,lombok,springdoc-openapi,h2,data-jdbc,liquibase,modulith" "$(deps_for h2 jdbc yes)" "h2 no testcontainers"
  assert_fails validate_options none none clean yes no          # CQRS without a database
  assert_fails validate_options sqlite jpa clean no no          # sqlite not offered
  assert_fails validate_options postgresql none clean no no     # database without access
  assert_fails validate_options none jpa clean no no            # access without a database
  validate_options postgresql jpa clean yes yes || fail "valid combo rejected"
  assert_eq "4.2.0" "$(latest_boot4 tests/fixtures/metadata.json)" "latest stable 4.x"
  ```
  The expected `4.2.0` holds for the fixture saved in Step 1. If the fixture gives another version, use that.
- [ ] **Step 3:** `bash tests/run.sh --offline` → FAIL.
- [ ] **Step 4:** Implement `lib/options.sh`. `validate_options` prints messages that say what is allowed, e.g. `CQRS requires a database (--db != none)`.
- [ ] **Step 5:** `bash tests/run.sh --offline` → all pass.
- [ ] **Step 6: Commit** `feat: map scaffold options to initializr dependencies`

---

### Task 3: Download from Initializr (`initializr.sh`)

**Files:**
- Create: `skills/spring-rest-scaffold/scripts/initializr.sh`, `tests/test_initializr.sh` (`# requires: network`)

**Interfaces:**
- Consumes: `validate_options`, `deps_for`, `latest_boot4` (Task 2).
- Produces: `initializr.sh --out DIR --group G --artifact A [--name N] [--package P] [--boot V] [--java 25] [--db none] [--access none|jpa|jdbc] [--arch clean] [--cqrs no] [--modulith no]`.
  - Defaults: `name=artifact`, `package=group.artifact` without hyphens, `boot` from `latest_boot4` on fresh metadata, `access=jpa` when there is a database.
  - Exit 0 and a project in `DIR`. Exit ≠0 leaves nothing in `DIR`.
  - Prints one line at the end: `deps=<list> boot=<v> java=<v>`.

- [ ] **Step 1: Failing test:**
  - `--db none` → `pom.xml` and `mvnw` exist, the pom contains `<java.version>25</java.version>` and `springdoc-openapi-starter-webmvc-ui`, it does not contain `testcontainers`, and there is no `src/main/resources/application.yaml`.
  - `--db postgresql --access jpa --modulith yes` → the pom contains `spring-boot-starter-data-jpa`, `liquibase-core`, `testcontainers`, `spring-modulith`. There is a `src/test/java/**/TestcontainersConfiguration.java`.
  - `--db h2 --access jdbc` → the pom does not contain `testcontainers`.
  - The directory exists and is not empty → fail, and the existing file stays untouched (Review Focus 3).
  - `--boot 9.9.9` → fail, and `DIR` does not exist afterwards (Review Focus 4).
  - `--db none --cqrs yes` → fail before any network call.
- [ ] **Step 2:** `bash tests/test_initializr.sh` → FAIL.
- [ ] **Step 3:** Implement the script:
  - `curl -sS -f` POST to `https://start.spring.io/starter.zip` with `type=maven-project`, `language=java`, `packaging=jar`
  - unzip into `mktemp -d` and then `mv` to `DIR`, so an error does not leave a half project
  - on an HTTP error, repeat the request without `-f` to print the Initializr's JSON message
- [ ] **Step 4:** `bash tests/test_initializr.sh` → pass.
- [ ] **Step 5: Commit** `feat: download base project from start.spring.io`

---

### Task 4: Assets in the root, template rendering, checkstyle in the pom (`apply-assets.sh`)

**Files:**
- Create: `scripts/lib/template.sh`, `scripts/apply-assets.sh`, `assets/pom/checkstyle-plugin.xml`, `assets/vscode/settings.json`, `assets/vscode/extensions.json`, `assets/CLAUDE.md`, a temporary minimal `assets/AGENTS.md.tmpl` (the full one comes in Task 5)
- Test: `tests/test_template.sh`, `tests/test_apply_assets.sh` (`# requires: network`)

**Interfaces:**
- Produces: `render_template TEMPLATE_FILE FLAG...` (in `lib/template.sh`).
  - Prints the template.
  - Keeps `<!-- if:FLAG -->…<!-- endif:FLAG -->` blocks only when FLAG was given, and always removes the marker lines.
  - No nesting: a nested block → exit ≠0.
  - Flags: `db cqrs modulith arch-clean arch-layered checkstyle openwiki`.
- Produces: `apply-assets.sh --project DIR --db X --access Y --arch Z --cqrs yes|no --modulith yes|no [--no-checkstyle] [--no-editorconfig] [--no-openwiki]`. Result in the root of `DIR`:
  - `lombok.config`, `AGENTS.md`, `CLAUDE.md` (only `@AGENTS.md`) always
  - `.editorconfig` unless `--no-editorconfig`
  - `checkstyle.xml` + plugin in the pom + `.vscode/settings.json` (`"java.checkstyle.configuration": "${workspaceFolder}/checkstyle.xml"`) unless `--no-checkstyle`
  - `.vscode/extensions.json` with recommendations `editorconfig.editorconfig`, `shengchen.vscode-checkstyle`, `vscjava.vscode-java-pack`
  - `openwiki/INSTRUCTIONS.md` + `.openwikiignore` unless `--no-openwiki`
  - tabs → 4 spaces in every `src/**/*.java` (`expand -t 4`)
  - Javadoc `/** Entry point of the <Name> application. */` above the `*Application` class in `src/main`, if missing
  - with a database: `src/main/resources/db/changelog/db.changelog-master.yaml` (`databaseChangeLog: []`) and `spring.jpa.hibernate.ddl-auto=validate` in `application.properties` when ACCESS=jpa

  It does not replace existing files that have different content. It skips them and prints `skip: <path> exists`.
- `assets/pom/checkstyle-plugin.xml`: `maven-checkstyle-plugin` (latest version on Maven Central) with a dependency override `com.puppycrawl.tools:checkstyle` (the latest version that loads the user's `checkstyle.xml` without errors), execution `validate`/`check`, `configLocation`, `consoleOutput=true`, `failOnViolation=true`, `violationSeverity=warning`, `includeTestSourceDirectory=false`. It goes before the first `</plugins>` of the pom.

- [ ] **Step 1: Failing test** `tests/test_template.sh`: a template with `A`, `<!-- if:db -->B<!-- endif:db -->`, `<!-- if:cqrs -->C<!-- endif:cqrs -->` (on separate lines).
  - `render_template t db` → `A\nB`
  - `render_template t` → `A`
  - no `<!--` in the output
  - nested block → fail
- [ ] **Step 2: Failing test** `tests/test_apply_assets.sh`:
  - Scenario A: `initializr.sh --db none` in temp + `apply-assets.sh` →
    - `cmp` of the user's three files with the assets
    - `assert_contains pom.xml maven-checkstyle-plugin`
    - no `\t` in `src/**/*.java`
    - `CLAUDE.md` == `@AGENTS.md`
    - `JAVA_HOME=<jdk25> ./mvnw -q verify` → exit 0
  - Scenario B: a second `apply-assets.sh` run → `grep -c maven-checkstyle-plugin pom.xml` == 1 and a single Javadoc on the Application (Review Focus 5).
  - Scenario C: `--no-checkstyle --no-openwiki` → `assert_no_file checkstyle.xml`, `assert_no_file openwiki/INSTRUCTIONS.md`, `assert_not_contains pom.xml maven-checkstyle-plugin`.

  JDK 25 is found from `$JAVA25_HOME`, otherwise from `~/.sdkman/candidates/java/25*`. If it is not found, the test fails with a message.
- [ ] **Step 3:** Run both tests → FAIL.
- [ ] **Step 4:** Implement `lib/template.sh`, `apply-assets.sh` and the assets.
- [ ] **Step 5:** Run the tests → pass. If `./mvnw verify` reports checkstyle violations in the Initializr code, fix them in `apply-assets.sh` (deterministically), not by changing `checkstyle.xml`.
- [ ] **Step 6: Commit** `feat: install project rules at root and wire checkstyle into maven`

---

### Task 5: `AGENTS.md.tmpl` content and OpenWiki (caveman)

**Files:**
- Modify: `assets/AGENTS.md.tmpl`
- Create: `assets/openwiki/INSTRUCTIONS.md`, `assets/openwikiignore`
- Test: extend `tests/test_template.sh`

**Interfaces:**
- Consumes: `render_template` (Task 4), the flags of Task 4.

- [ ] **Step 1: Failing test:**
  - `render_template assets/AGENTS.md.tmpl` (no flags) → contains `## Architecture`, `## Code style`, `## Documentation style`, `## Git commits`, `## Lombok`, and does not contain `Liquibase`, `CQRS`, `Modulith`.
  - With `db cqrs modulith arch-clean checkstyle openwiki` → contains `Liquibase`, `command/`, `query/`, `ModularityTests`, `checkstyle.xml`, `CheckStyle-IDEA`, `openwiki/`.
  - With `arch-layered` → contains `service`, does not contain `application/`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Write the template in English (agents read it, and everyone understands English). Sections:
  - **Architecture**: one block per architecture, the structure of spec 5.4 and "how to add a feature"
  - **Code style**: follow the root `checkstyle.xml` and `.editorconfig`. The most frequent rules: Javadoc on public types with a sentence that ends in a full stop, import order STATIC → java → third-party, no `*` imports, line ≤160. `./mvnw verify` before every commit.
  - **Database** (`if:db`): schema only through a new Liquibase changeset, never change an existing one, `ddl-auto=validate`
  - **Configuration**: only `application.properties`
  - **IDE setup** (`if:checkstyle`): IntelliJ, by installing the CheckStyle-IDEA plugin pointed at the root `checkstyle.xml`. VS Code, with the recommended extensions from `.vscode/extensions.json`. This is the "project README" for the IDE that spec 5.6 talks about.
  - **Documentation style**: caveman
  - **Git commits** and **Lombok**: only the heading and `_To be defined._`

  `openwiki/INSTRUCTIONS.md` describes the caveman style explicitly, without mentioning the caveman skill:
  - short declarative sentences
  - no introductions or filler
  - lists and tables before prose
  - technical terms and code names as they are
  - one topic per page
  - a two-line "right/wrong" example

  `openwikiignore` contains `target/`, `.mvn/`, `mvnw*`, `*.log`, `.idea/`, `.vscode/`.
- [ ] **Step 4:** Run → pass.
- [ ] **Step 5: Commit** `feat: add AGENTS.md template and caveman-style openwiki instructions`

---

### Task 6: References for the agent

**Files:**
- Create in `skills/spring-rest-scaffold/references/`: `options.md`, `code-style.md`, `persistence.md`, `architecture-layered.md`, `architecture-clean.md`, `modulith.md`, `cqrs.md`

Each file is in English, ≤150 lines, starts with "When to read this" and gives **concrete** package and class names for the example. The example is a `greeting` feature without a database and a `note` feature (id, text, createdAt) with one.

- `options.md`: the options table of spec 5.3, the combination rules and the exact flags of `initializr.sh` / `apply-assets.sh`.
- `code-style.md`: the `checkstyle.xml` rules that affect writing code, with one correct class example (Javadoc, imports, annotations on their own line, `final`/records), and that Lombok does not remove the need for Javadoc on types.
- `persistence.md`: JPA and JDBC examples for `note`, the first changeset (`001-create-note.yaml`) added to the master, Testcontainers with the Initializr's `TestcontainersConfiguration` (`@Import`), embedded databases without it, `@DataJpaTest`/`@DataJdbcTest`.
- `architecture-layered.md`: `web/`, `service/`, `repository/`, `config/`.
- `architecture-clean.md`: `domain/`, `application/<feature>/`, `infrastructure/`, `web/`. The dependency rule (domain ← application ← infrastructure/web). Ports are interfaces in `domain`/`application`. No framework annotations in `domain`, except JPA entities, which stay in `infrastructure` as a separate persistence model.
- `modulith.md`: one top-level package per module, `ModularityTests` with `ApplicationModules.of(<App>.class).verify()`, the architecture inside each module, communication through events.
- `cqrs.md`: `application/<feature>/command/` (`CreateNoteCommand` record + `CreateNoteHandler`) and `query/` (`GetNoteQuery` + `GetNoteHandler`). Handlers are Spring beans, no mediator. Same datasource.

- [ ] **Step 1:** Write the files.
- [ ] **Step 2:** Every Java code example in the references goes into a temporary `src/main/java` of a Task 4 project and passes `./mvnw -q checkstyle:check`. Run it and keep the output.
- [ ] **Step 3:** `bash tests/validate-skill.sh skills/spring-rest-scaffold` → 0.
- [ ] **Step 4: Commit** `docs: add architecture, persistence and code-style references`

---

### Task 7: Complete `SKILL.md` and `check-env.sh`

**Files:**
- Create: `scripts/check-env.sh`, `tests/test_check_env.sh`
- Modify: `skills/spring-rest-scaffold/SKILL.md`

**Interfaces:**
- Produces: `check-env.sh --java 25 [--needs-docker yes|no]`.
  - Checks `curl`, `unzip`, `jq`, `git`.
  - Checks that the major version of `${JAVA_HOME:-java on the PATH}` is ≥ `--java`.
  - If Docker is needed, checks `docker info`.
  - Exit 0, or ≠0 with one line per problem and a suggested fix. For Java: "set JAVA_HOME to a JDK ≥ 25, e.g. `export JAVA_HOME=$(ls -d ~/.sdkman/candidates/java/25*)`".

- [ ] **Step 1: Failing test** `tests/test_check_env.sh`. With a fake `java` on the PATH that prints `openjdk version "21.0.2"` and an empty `JAVA_HOME`:
  - `check-env.sh --java 25` → fail, and stdout contains `JAVA_HOME`
  - with a fake `java` 25 → pass
  - with a fake `docker` that returns 1 and `--needs-docker yes` → fail with `Docker`
- [ ] **Step 2:** Run → FAIL. **Step 3:** implement. **Step 4:** pass.
- [ ] **Step 5:** Write `SKILL.md`.
  - Frontmatter: `name: spring-rest-scaffold`. A `description` that says "Scaffold a new Spring Boot 4 REST API project with personal standards (Lombok, springdoc, Liquibase, checkstyle, Clean Architecture/layered, Modulith, CQRS). Use when the user asks to create, start or scaffold a new Spring Boot / REST API project.". `license: MIT`. `compatibility: Requires bash, curl, unzip, jq, git, JDK 25+, network access; Docker for non-embedded databases.`
  - Body, steps in the order of spec 5.5:
    1. questions in one message with the defaults, enforcing the combination rules with an explanation
    2. `scripts/check-env.sh`
    3. `scripts/initializr.sh`
    4. `scripts/apply-assets.sh`
    5. read **only** the relevant `references/`
    6. write the structure and the example with tests
    7. `./mvnw verify` until it passes, never changing `checkstyle.xml` or skipping with `-Dcheckstyle.skip`
    8. `git init` and the commit `chore: initial project scaffold`
    9. with OpenWiki, give the user the `openwiki --init` command
    10. final summary: options, rule files in the root, the IntelliJ instruction for CheckStyle-IDEA

    Every script is called with a path relative to the skill folder.
- [ ] **Step 6:** `bash tests/run.sh --offline` → all pass (including the validator on the real skill).
- [ ] **Step 7: Commit** `feat: add SKILL.md workflow and environment check`

---

### Task 8: `install.sh`

**Files:**
- Create: `install.sh`, `tests/test_install.sh`

**Interfaces:**
- Produces: `install.sh [--uninstall] [--target DIR]...`.
  - Default targets: `$HOME/.claude/skills` and `$HOME/.agents/skills`.
  - Creates the symlink `<target>/spring-rest-scaffold → <repo>/skills/spring-rest-scaffold` (absolute path).
  - If something that is not our symlink is already there → `skip` with a message, no change.
  - `--uninstall` deletes only symlinks that point to the repo.

- [ ] **Step 1: Failing test** with `HOME=$(mktemp -d)`:
  - install → two symlinks pointing to the right place
  - a second install → the same result, exit 0
  - an existing real `~/.claude/skills/spring-rest-scaffold` directory → stays untouched and the output contains `skip`
  - `--uninstall` → symlinks deleted, the real directory stays
- [ ] **Step 2:** FAIL. **Step 3:** implement. **Step 4:** pass.
- [ ] **Step 5:** Confirm the Codex folder: read the current Codex skills documentation. If it reads a folder other than `~/.agents/skills`, add it to the defaults and the test. Note the result in the README.
- [ ] **Step 6: Commit** `feat: add cross-agent install script`

---

### Task 9: README (educational)

**Files:**
- Create: `README.md`

Sections:
- What it is.
- Installation (`./install.sh`) and where the symlinks go for each tool.
- How a skill works: frontmatter, progressive disclosure, and the why of `scripts/`, `references/`, `assets/`, pointing to concrete files in the repo.
- How to add a new option: which files change (`options.sh`, test, `options.md`, template flag).
- How to run the tests (`tests/run.sh`, `--offline`, `JAVA25_HOME`).
- IntelliJ / VS Code.
- Future work: commit/Lombok rules, Gradle, packaging as a Claude Code plugin.

- [ ] **Step 1:** Write the README. Every command in it must have run once in this repo.
- [ ] **Step 2: Commit** `docs: add README explaining the skill and how to extend it`

---

### Task 10: End-to-end with real agents

**Files:**
- Create: `docs/e2e/RESULTS.md`

- [ ] **Step 1:** `./install.sh`
- [ ] **Step 2:** For each combination, in `mktemp -d` and with `JAVA_HOME` set to a JDK 25, ask the agent non-interactively (`claude -p "<prompt>"`) to set up the project, with the options spelled out in the prompt:
  - a. `--db none --arch clean`
  - b. `--db postgresql --access jpa --arch clean --cqrs yes --modulith yes`
  - c. `--db h2 --access jdbc --arch layered`
- [ ] **Step 3:** For each project check:
  - `./mvnw verify` → BUILD SUCCESS
  - root: `.editorconfig`, `checkstyle.xml`, `lombok.config`, `AGENTS.md`, `CLAUDE.md`
  - no `application.yaml`/`.yml`
  - the packages match the architecture reference
  - in (b) there is a `ModularityTests` and it passes
  - `git log --oneline` has one commit
- [ ] **Step 4:** Repeat (a) with OpenCode (`opencode run "<prompt>"`), if it is installed. If it is not, record it as not checked.
- [ ] **Step 5:** Record in `docs/e2e/RESULTS.md` for each run: tool, combination, result, what was fixed in the skill. Every failure leads to a fix in the skill and a repeat of the same combination.
- [ ] **Step 6: Commit** `test: record end-to-end scaffold results`
