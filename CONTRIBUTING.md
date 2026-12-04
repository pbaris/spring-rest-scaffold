# Contributing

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
