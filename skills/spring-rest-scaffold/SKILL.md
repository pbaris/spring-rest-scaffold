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
for every IDE, the Maven build and every agent.

The scripts below live in this skill's directory. Call them by their full path inside it.
Deterministic work is done by the scripts; you do the parts that need judgement (package layout, example code).

## 1. Ask for the options

Read `references/options.md`. Then ask the user **in one message**, showing **every** option below with its
default filled in, so they can answer "ok" or change only what they want. Every option is the user's to set;
never fix one silently.

- target directory
- groupId (`com.example`), artifactId
- name (default: artifactId) and package (default: groupId + artifactId without hyphens, lowercase).
  Compute these defaults from the answers above and show them, so the user can change them.
- database (`none`) and, if any, data access `jpa`/`jdbc` (`jpa`)
- Spring Modulith yes/no (no), architecture `clean`/`layered` (`clean`), CQRS yes/no (no)
- `.editorconfig`, checkstyle, OpenWiki (all yes)
- Spring Boot (latest stable 4.x) and Java (25)

Enforce the rules in `references/options.md` (no CQRS without a database). If the user already gave some
options, do not ask for them again. Pass every value to the scripts explicitly, defaults included.

## 2. Check the environment

```bash
scripts/check-env.sh --java <java> --needs-docker <yes if the database is not none and not h2/hsql/derby, else no>
```

If it reports a problem, show it to the user and stop until it is fixed. A wrong JDK is the most common one:
use the `JAVA_HOME` it suggests for every `./mvnw` call below.

## 3. Download the base project

```bash
scripts/initializr.sh --out <dir> --group <g> --artifact <a> --name <n> --package <p> \
    --db <db> --access <access> --arch <arch> --cqrs <yes|no> --modulith <yes|no> --java <v> [--boot <v>]
```

It refuses a non-empty target directory. Never delete the user's files to make it pass; ask for another directory.

## 4. Install the project rules

```bash
scripts/apply-assets.sh --project <dir> --db <db> --access <access> --arch <arch> \
    --cqrs <yes|no> --modulith <yes|no> [--no-checkstyle] [--no-editorconfig] [--no-openwiki]
```

This puts the rule files in the project root, adds checkstyle to `pom.xml`, renders `AGENTS.md`, fixes the
Initializr code for checkstyle, and prepares Liquibase when there is a database.

## 5. Read only what applies

Always read `references/code-style.md`. Then only the ones that match the options:

- `references/architecture-clean.md` or `references/architecture-layered.md`
- `references/persistence.md` when there is a database
- `references/modulith.md` when Modulith is on
- `references/cqrs.md` when CQRS is on

## 6. Write the structure and the example

Create the packages and the small example feature exactly as the references describe, with tests for each
layer. Keep it minimal: the example shows the structure, it is not business code.

- Spring configuration only in `application.properties`. Never create `application.yml`/`.yaml`.
- Schema only through Liquibase changesets.
- Every public type gets a Javadoc comment.

## 7. Verify

```bash
cd <dir> && JAVA_HOME=<jdk> ./mvnw -B verify
```

It must end with `BUILD SUCCESS`. Fix the code until it does. Never edit `checkstyle.xml`, never skip
checks (`-Dcheckstyle.skip`, `-DskipTests`) and never report success without this output. If it cannot pass
because of the environment (e.g. no Docker), say so plainly.

## 8. First commit

```bash
cd <dir> && git init && git add -A && git commit -m "chore: initial project scaffold"
```

## 9. Wrap up

Tell the user, briefly:

- the options used and the example endpoints (Swagger UI at `/swagger-ui.html`)
- the rule files in the project root and that `AGENTS.md` holds the rules for future work
- IntelliJ: install the CheckStyle-IDEA plugin and point it to `checkstyle.xml`; VS Code: install the
  recommended extensions
- OpenWiki (if chosen): run `openwiki --init` in the project to generate the docs (it needs an API key or
  `openwiki integrations install <agent>`); the style rules are already in `openwiki/INSTRUCTIONS.md`
