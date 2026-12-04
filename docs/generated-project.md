# Files in the generated project

What the skill leaves in a new project, and what goes into Git. Some files appear only with their option.

## Files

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
| `src/main/resources/openapi-readme.md` | you write it (optional, with OpenAPI): the API description in Markdown, shown in Swagger UI or Scalar |
| `compose.yaml` | Docker Compose: `./mvnw spring-boot:run` starts the database (non-embedded databases, except Db2) |
| `.vscode/` | shared settings and recommended extensions for VS Code |
| `.github/workflows/ci.yml` | GitHub Actions: `./mvnw -B verify` on every push to `main` and every pull request |
| `openwiki/INSTRUCTIONS.md` | [OpenWiki](https://docs.langchain.com/oss/openwiki/overview): short (caveman) documentation style |

## What goes into Git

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

