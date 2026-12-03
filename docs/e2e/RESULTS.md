# End-to-end results

Date: 2026-12-02 · Spring Boot 4.2.0 · Java 25 (sdkman 25.0.2-open) · Docker 29.10

## How they ran

The plan was to run independent agents (`claude -p`) with the skill as a project-level skill.
The machine's `claude` CLI was **not logged in** ("this login reached its time limit"), so:

- Steps 2-4 (`check-env.sh`, `initializr.sh`, `apply-assets.sh`) ran exactly as `SKILL.md` describes them.
- Steps 5-8 (structure, example, `verify`, commit) were done by the agent of the development session,
  following the `references/`. That agent also wrote the skill, so this is **not an independent test**.
- OpenCode is not installed: **not checked**.

## Results

| # | Combination | Run by | `./mvnw verify` | Notes |
|---|---|---|---|---|
| a | `none`, clean | scripts + `tests/test_apply_assets.sh` | BUILD SUCCESS | scaffold only, no example code |
| b | `postgresql` + JPA, clean, CQRS, Modulith | session agent | BUILD SUCCESS (5 tests) | Testcontainers PostgreSQL, `ModularityTests`, checkstyle |
| c | `h2` + JDBC, layered | session agent | BUILD SUCCESS (3 tests) | |
| d | `mysql` + JPA, Modulith | `tests/test_apply_assets.sh` | BUILD SUCCESS | scaffold only; found in the final review |
| — | all | OpenCode | not run | not installed |

Common to b and c: rule files in the root, no `application.yaml`, one commit.

## What was fixed in the skill

1. **`TestcontainersConfiguration` package-private** (b): tests in sub-packages did not compile.
   → `apply-assets.sh` makes it `public`.
2. **Missing `event_publication` table** (b): Modulith + JPA + `ddl-auto=validate` → the app did not start.
   → New asset `liquibase/000-modulith-event-publication.yaml` (XML since then), the schema Hibernate gives
   for Modulith 2.2. It is added automatically when there is a database and Modulith.
3. **`@Table("note")` with Spring Data JDBC** (c): breaks on H2/Oracle/DB2 because of quoting.
   → `persistence.md` now says not to write names in the annotations.
4. **ProblemDetail**: 404 responses were not ProblemDetail without configuration.
   → `apply-assets.sh` sets `spring.mvc.problemdetails.enabled=true`.
5. **UUID on MySQL** (final review): Liquibase creates `char(36)`, Hibernate expects `binary(16)`.
   → `spring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=CHAR` for MySQL + JPA.
6. **GNU-only commands** (final review): `grep -P`, `sed -i` broke on macOS. → portable versions,
   `tests/test_portability.sh`.

## Still open

- Oracle, SQL Server, DB2, MariaDB: not tested (large images). They may need similar type settings.
- An independent run with `claude -p` after `claude auth login`, for the three combinations.
- A run with OpenCode.
