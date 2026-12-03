# Persistence

When to read this: the user chose a database (`--db` ≠ none).

## What the scripts already did

- Dependencies: driver, `data-jpa` or `data-jdbc`, `liquibase`, and `testcontainers` for non-embedded databases.
- `src/main/resources/db/changelog/db.changelog-master.xml` (empty `databaseChangeLog`, or with Modulith an
  include of `changes/000-modulith-event-publication.xml`, the table Spring Modulith needs for its events),
  and `spring.liquibase.change-log=classpath:db/changelog/db.changelog-master.xml` in `application.properties`.
  Add your includes **after** the existing ones. Changelogs are **XML only**; never add YAML changelogs.
- JPA only: `spring.jpa.hibernate.ddl-auto=validate` in `application.properties`.
- Non-embedded databases: Initializr generated `TestcontainersConfiguration` (a `@TestConfiguration` with a
  `@ServiceConnection` container, made `public` by the script so tests in sub-packages can import it) and
  `Test<App>Application` (run the app locally against a container).

## Schema with Liquibase

Every schema change is a new file in `src/main/resources/db/changelog/changes/`, included from the master:

```xml
<!-- db.changelog-master.xml: one include per changeset file, in order -->
<include file="changes/001-create-note.xml" relativeToChangelogFile="true"/>
```

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!-- changes/001-create-note.xml -->
<databaseChangeLog xmlns="http://www.liquibase.org/xml/ns/dbchangelog"
                   xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
                   xsi:schemaLocation="http://www.liquibase.org/xml/ns/dbchangelog
                       http://www.liquibase.org/xml/ns/dbchangelog/dbchangelog-latest.xsd">

    <changeSet id="001-create-note" author="scaffold">
        <createTable tableName="note">
            <column name="id" type="uuid">
                <constraints primaryKey="true" nullable="false"/>
            </column>
            <column name="text" type="varchar(500)">
                <constraints nullable="false"/>
            </column>
            <column name="created_at" type="timestamp with time zone">
                <constraints nullable="false"/>
            </column>
        </createTable>
    </changeSet>
</databaseChangeLog>
```

Use types every supported database understands (`uuid`, `varchar`, `timestamp with time zone`, `bigint`, `boolean`).
Liquibase maps them per database. `ddl-auto=validate` then checks that Hibernate agrees. The script already set:

- MySQL and Db2: `uuid` is `char(36)`, so `spring.jpa.properties.hibernate.type.preferred_uuid_jdbc_type=CHAR`.
- SQL Server: `timestamp with time zone` is `datetime2`, so `Instant` is stored as `TIMESTAMP` in UTC
  (`preferred_instant_jdbc_type=TIMESTAMP`, `hibernate.jdbc.time_zone=UTC`).
If validation reports a "wrong column type", fix the mapping (property or `@JdbcTypeCode`), never switch off `validate`.

## JPA (`--access jpa`)

- Clean Architecture: the entity (`NoteEntity`) lives in `infrastructure/note/`, with a Spring Data
  `JpaRepository<NoteEntity, UUID>` and an adapter class implementing the domain port. Map entity ↔ domain object
  in the adapter.
- Layered: the entity lives in `domain/`, the repository in `repository/`.
- Entities: `@Getter`, `@Setter`, `@EqualsAndHashCode(onlyExplicitlyIncluded = true)` with
  `@EqualsAndHashCode.Include` on the id; never `@Data` (example in `code-style.md`).
- Column names in snake_case (`created_at`) match the Liquibase changeset; `ddl-auto=validate` checks them at startup.

## JDBC (`--access jdbc`)

- Spring Data JDBC: an aggregate class with `@Id` and a plain `@Table` (no name), and a `CrudRepository<Note, UUID>`.
  Do **not** write table or column names in annotations (`@Table("note")`): Spring Data JDBC quotes identifiers,
  so a lower-case name breaks on databases that store unquoted names in upper case (H2, Oracle, DB2).
  The default naming (class `Note` → table `note`, field `createdAt` → column `created_at`) already matches the
  Liquibase changeset on every database.
- Spring Data JDBC treats a non-null id as "existing" and runs an UPDATE. For client-generated UUIDs, implement
  `Persistable<UUID>` with an `isNew()` flag, or generate the id in the database.

## Tests

- Persistence test: `@DataJpaTest` or `@DataJdbcTest`.
  - Non-embedded database: add `@Import(TestcontainersConfiguration.class)` and
    `@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)` so the test uses the container.
  - Embedded database: no extra annotations.
- The generated `*ApplicationTests` (full context) already imports `TestcontainersConfiguration` for
  non-embedded databases. Keep it.
- Local runs: PostgreSQL, MySQL, MariaDB, SQL Server and Oracle get `compose.yaml` and
  `spring-boot-docker-compose`, so `./mvnw spring-boot:run` starts the database. `apply-assets.sh` pinned
  the image (a major or LTS tag instead of `:latest`); keep the image in `compose.yaml` the same as in
  `TestcontainersConfiguration`, and never go back to `:latest`. Db2 has no Compose support: use
  `./mvnw spring-boot:test-run`. Compose is skipped in tests.
- Non-embedded databases need Docker for `./mvnw verify`. If Docker is not available, say so clearly; do not
  report the build as passing.
