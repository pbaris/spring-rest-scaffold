# spring-rest-scaffold Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ένα φορητό Agent Skill (`spring-rest-scaffold`) που στήνει νέο Spring Boot 4 REST API με τα standards του χρήστη, και κρατάει τους κανόνες μέσα στο project για IDE, Maven και agents.

**Architecture:** Οι ντετερμινιστικές δουλειές γίνονται από bash scripts μέσα στο skill:
- επιλογές → dependencies
- λήψη από το start.spring.io
- αντιγραφή assets
- render του `AGENTS.md`
- έγχυση checkstyle στο `pom.xml`
- tabs → κενά

Ο agent, με οδηγό το `SKILL.md` και τα `references/`, κάνει τις ερωτήσεις, γράφει τη δομή πακέτων και το παράδειγμα, και τρέχει το `./mvnw verify`.

**Tech Stack:** bash, curl, unzip, jq, Spring Initializr API, Maven, Checkstyle, Testcontainers, Agent Skills spec.

**Spec:** `docs/specs/2026-12-02-spring-rest-scaffold-design.md`

## Global Constraints

- Όνομα skill: `spring-rest-scaffold`, φάκελος `skills/spring-rest-scaffold/`.
- Frontmatter του `SKILL.md`: μόνο `name`, `description` (≤1024 χαρακτήρες), `license`, `compatibility`, `metadata`.
- `SKILL.md` < 500 γραμμές. Κάθε αναφορά σε αρχείο είναι ένα επίπεδο βάθος (`references/x.md`, `assets/x`, `scripts/x.sh`).
- Defaults: Boot = τελευταία σταθερή `4.x` από το metadata (σήμερα `4.2.0`), Java = `25`, `type=maven-project`, `language=java`.
- Πάντα dependencies: `web,actuator,validation,lombok,springdoc-openapi`.
- Βάσεις: `none` (default), `postgresql`, `mysql`, `mariadb`, `sqlserver`, `oracle`, `db2`, `h2`, `hsql`, `derby`. Όχι `sqlite`.
- Με βάση: + driver id, + `data-jpa` ή `data-jdbc` (default `jpa`), + `liquibase`. Για μη-embedded βάσεις: + `testcontainers`. Embedded = `h2`, `hsql`, `derby`.
- Modulith: + `modulith`.
- Απαγορεύεται CQRS με βάση `none`. Με Modulith η αρχιτεκτονική εφαρμόζεται μέσα σε κάθε module.
- Ρυθμίσεις του Spring μόνο σε `application.properties`. Το changelog του Liquibase σε YAML (`db/changelog/db.changelog-master.yaml`).
- Τα `.editorconfig`, `checkstyle.xml`, `lombok.config`, `AGENTS.md`, `CLAUDE.md` μπαίνουν στο **root** του παραγόμενου project. Τα τρία πρώτα είναι αυτούσια αντίγραφα των αρχείων του χρήστη (`/home/panos/Desktop/temp/srs/`).
- Checkstyle στο Maven: `configLocation=${project.basedir}/checkstyle.xml`, φάση `validate`, `failOnViolation=true`, `includeTestSourceDirectory=false` (δική μας απόφαση: τα tests δεν θέλουν Javadoc).
- Κανόνες για commits και Lombok: κενές ενότητες `## Git commits` και `## Lombok` στο `AGENTS.md`.
- Κανένα script δεν σβήνει ή αντικαθιστά κάτι που δεν δημιούργησε το ίδιο.

## Review Focus

1. **Το JDK του συστήματος είναι παλαιότερο από το ζητούμενο** (εδώ: `java` 21, ζητείται 25). Αναμενόμενο: ο έλεγχος περιβάλλοντος σταματάει με καθαρό μήνυμα που λέει πώς ορίζεται το `JAVA_HOME`. Δεν πρέπει να φτάσει σε ακατανόητο σφάλμα του Maven. *(Task 7: `check-env` test)*
2. **Βάση σε container χωρίς Docker.** Αναμενόμενο: ο έλεγχος περιβάλλοντος το λέει πριν το build και ο agent δεν το παρουσιάζει σαν επιτυχία. *(Task 7)*
3. **Ο φάκελος-στόχος υπάρχει ήδη και δεν είναι άδειος.** Αναμενόμενο: το `initializr.sh` αρνείται και δεν γράφει τίποτα. *(Task 3)*
4. **Το start.spring.io δεν απαντάει ή απορρίπτει τον συνδυασμό** (HTTP 400, π.χ. Boot χωρίς τη ζητούμενη Java). Αναμενόμενο: έξοδος ≠ 0 με το μήνυμα του Initializr, χωρίς μισό project. *(Task 3)*
5. **Το `apply-assets.sh` τρέχει δεύτερη φορά στο ίδιο project.** Αναμενόμενο: idempotent, δηλαδή δεν μπαίνει δεύτερο checkstyle plugin στο `pom.xml` και δεν διπλασιάζεται Javadoc. *(Task 4)*

---

## File Structure

```
spring-rest-scaffold/
├── .gitignore
├── README.md                                   ← Task 9
├── install.sh                                  ← Task 8
├── tests/
│   ├── lib.sh                                  ← assert helpers (Task 1)
│   ├── run.sh                                  ← τρέχει όλα τα test_*.sh (Task 1)
│   ├── fixtures/metadata.json                  ← αποθηκευμένο metadata του Initializr (Task 2)
│   ├── test_validate_skill.sh                  ← Task 1
│   ├── test_options.sh                         ← Task 2
│   ├── test_initializr.sh                      ← Task 3 (δίκτυο)
│   ├── test_template.sh                        ← Task 4
│   ├── test_apply_assets.sh                    ← Task 4 (δίκτυο + Maven)
│   ├── test_check_env.sh                       ← Task 7
│   ├── test_install.sh                         ← Task 8
│   └── validate-skill.sh                       ← ελεγκτής spec (Task 1)
├── docs/e2e/RESULTS.md                         ← Task 10
└── skills/spring-rest-scaffold/
    ├── SKILL.md                                ← stub στο Task 1, πλήρες στο Task 7
    ├── scripts/
    │   ├── lib/options.sh                      ← Task 2
    │   ├── lib/template.sh                     ← Task 4
    │   ├── initializr.sh                       ← Task 3
    │   ├── apply-assets.sh                     ← Task 4
    │   └── check-env.sh                        ← Task 7
    ├── references/                             ← Task 6
    └── assets/
        ├── editorconfig, checkstyle.xml, lombok.config   ← Task 1 (αντίγραφα)
        ├── pom/checkstyle-plugin.xml           ← Task 4
        ├── vscode/settings.json, vscode/extensions.json  ← Task 4
        ├── AGENTS.md.tmpl                      ← Task 5
        ├── CLAUDE.md                           ← Task 4
        ├── openwiki/INSTRUCTIONS.md            ← Task 5
        └── openwikiignore                      ← Task 5
```

---

### Task 1: Repo, test harness και ελεγκτής του skill

**Files:**
- Create: `.gitignore`, `tests/lib.sh`, `tests/run.sh`, `tests/validate-skill.sh`, `tests/test_validate_skill.sh`
- Create: `skills/spring-rest-scaffold/SKILL.md` (stub), `assets/editorconfig`, `assets/checkstyle.xml`, `assets/lombok.config`

**Interfaces:**
- Produces: `tests/lib.sh` με `assert_eq EXPECTED ACTUAL MSG`, `assert_file PATH`, `assert_no_file PATH`, `assert_contains FILE PATTERN`, `assert_not_contains FILE PATTERN`, `assert_fails CMD...`. Όλα επιστρέφουν ≠0 και τυπώνουν `FAIL: MSG`.
- Produces: `tests/run.sh [--offline]`. Τρέχει κάθε `tests/test_*.sh`. Με `--offline` παραλείπει όσα αρχεία έχουν τη γραμμή `# requires: network`. Τυπώνει `N passed, M failed` και επιστρέφει ≠0 αν υπάρχει αποτυχία.
- Produces: `tests/validate-skill.sh SKILL_DIR`. Επιστρέφει 0 αν το skill είναι έγκυρο, αλλιώς τυπώνει κάθε παράβαση.

- [ ] **Step 1:** `git init`, `.gitignore` (`/tmp/`, `*.zip`, `.idea/`, `.vscode/` μόνο στη ρίζα του repo). Αντέγραψε αυτούσια τα `/home/panos/Desktop/temp/srs/{.editorconfig,checkstyle.xml,lombok.config}` στο `skills/spring-rest-scaffold/assets/` (το `.editorconfig` γίνεται `editorconfig`). Έλεγξε με `cmp` ότι είναι πανομοιότυπα.
- [ ] **Step 2: Γράψε το failing test** `tests/test_validate_skill.sh`. Δημιουργεί σε `mktemp -d` προσωρινά skills και ελέγχει:
  - έγκυρο skill (`name: good-skill`, φάκελος `good-skill`) → exit 0
  - `name` διαφορετικό από τον φάκελο → fail
  - `name` με κεφαλαία ή `--` → fail
  - `description` 1025 χαρακτήρων → fail
  - frontmatter με `allowed-tools` ή `model` → fail (μη φορητά)
  - `SKILL.md` με 500 γραμμές → fail
  - αναφορά `references/missing.md` στο σώμα → fail
  - το πραγματικό `skills/spring-rest-scaffold` → exit 0
- [ ] **Step 3:** Τρέξε `bash tests/run.sh --offline`. Αναμένεται FAIL, γιατί δεν υπάρχει ακόμα `validate-skill.sh`.
- [ ] **Step 4:** Υλοποίησε τα `tests/lib.sh`, `tests/run.sh` και `tests/validate-skill.sh`. Ο ελεγκτής:
  - διαβάζει το frontmatter ανάμεσα στα πρώτα `---`
  - ελέγχει όνομα με regex `^[a-z0-9]+(-[a-z0-9]+)*$` και μέγεθος 1–64
  - επιτρέπει μόνο τα keys `name|description|license|compatibility|metadata`
  - ελέγχει `wc -l` < 500
  - βρίσκει κάθε `(references|assets|scripts)/[A-Za-z0-9._/-]+` στο σώμα και ελέγχει ότι υπάρχει

  Γράψε και stub `SKILL.md` με έγκυρο frontmatter και μία γραμμή σώματος.
- [ ] **Step 5:** Τρέξε `bash tests/run.sh --offline`. Αναμένεται `1 passed, 0 failed`.
- [ ] **Step 6: Commit** `chore: bootstrap repo, test harness and skill validator`

---

### Task 2: Επιλογές → dependencies (`lib/options.sh`)

**Files:**
- Create: `skills/spring-rest-scaffold/scripts/lib/options.sh`, `tests/test_options.sh`, `tests/fixtures/metadata.json`

**Interfaces:**
- Produces (sourced functions, χωρίς side effects):
  - `validate_options DB ACCESS ARCH CQRS MODULITH`: 0 ή ≠0 με μήνυμα στο stderr. Τιμές: DB από το Global Constraints, ACCESS `jpa|jdbc|none`, ARCH `layered|clean`, CQRS `yes|no`, MODULITH `yes|no`. Με DB=`none` το ACCESS πρέπει να είναι `none`.
  - `is_embedded DB`: 0 για `h2|hsql|derby`.
  - `deps_for DB ACCESS MODULITH`: τυπώνει comma list με την παρακάτω σειρά.
  - `latest_boot4 METADATA_JSON_FILE`: τυπώνει το πρώτο id στο `.bootVersion.values` που ξεκινάει με `4.` και δεν περιέχει `SNAPSHOT|M[0-9]|RC`.

- [ ] **Step 1:** `curl -s -H 'Accept: application/vnd.initializr.v2.3+json' https://start.spring.io/metadata/client > tests/fixtures/metadata.json`
- [ ] **Step 2: Failing test** `tests/test_options.sh`:
  ```bash
  assert_eq "web,actuator,validation,lombok,springdoc-openapi" "$(deps_for none none no)" "no db"
  assert_eq "web,actuator,validation,lombok,springdoc-openapi,postgresql,data-jpa,liquibase,testcontainers" "$(deps_for postgresql jpa no)" "postgres jpa"
  assert_eq "web,actuator,validation,lombok,springdoc-openapi,h2,data-jdbc,liquibase,modulith" "$(deps_for h2 jdbc yes)" "h2 no testcontainers"
  assert_fails validate_options none none clean yes no          # CQRS χωρίς βάση
  assert_fails validate_options sqlite jpa clean no no          # sqlite εκτός
  assert_fails validate_options postgresql none clean no no     # βάση χωρίς access
  assert_fails validate_options none jpa clean no no            # access χωρίς βάση
  validate_options postgresql jpa clean yes yes || fail "valid combo rejected"
  assert_eq "4.2.0" "$(latest_boot4 tests/fixtures/metadata.json)" "latest stable 4.x"
  ```
  Το expected `4.2.0` ισχύει για το fixture που αποθηκεύτηκε στο Step 1. Αν το fixture δίνει άλλη έκδοση, βάλε αυτήν.
- [ ] **Step 3:** `bash tests/run.sh --offline` → FAIL.
- [ ] **Step 4:** Υλοποίησε το `lib/options.sh`. Το `validate_options` τυπώνει μηνύματα που λένε τι επιτρέπεται, π.χ. `CQRS requires a database (--db != none)`.
- [ ] **Step 5:** `bash tests/run.sh --offline` → όλα pass.
- [ ] **Step 6: Commit** `feat: map scaffold options to initializr dependencies`

---

### Task 3: Λήψη από το Initializr (`initializr.sh`)

**Files:**
- Create: `skills/spring-rest-scaffold/scripts/initializr.sh`, `tests/test_initializr.sh` (`# requires: network`)

**Interfaces:**
- Consumes: `validate_options`, `deps_for`, `latest_boot4` (Task 2).
- Produces: `initializr.sh --out DIR --group G --artifact A [--name N] [--package P] [--boot V] [--java 25] [--db none] [--access none|jpa|jdbc] [--arch clean] [--cqrs no] [--modulith no]`.
  - Defaults: `name=artifact`, `package=group.artifact` χωρίς παύλες, `boot` από `latest_boot4` πάνω σε φρέσκο metadata, `access=jpa` αν υπάρχει βάση.
  - Exit 0 και project στο `DIR`. Exit ≠0 χωρίς να μείνει τίποτα στο `DIR`.
  - Τυπώνει στο τέλος μία γραμμή `deps=<list> boot=<v> java=<v>`.

- [ ] **Step 1: Failing test:**
  - `--db none` → υπάρχουν `pom.xml` και `mvnw`, το pom περιέχει `<java.version>25</java.version>` και `springdoc-openapi-starter-webmvc-ui`, δεν περιέχει `testcontainers`, δεν υπάρχει `src/main/resources/application.yaml`.
  - `--db postgresql --access jpa --modulith yes` → το pom περιέχει `spring-boot-starter-data-jpa`, `liquibase-core`, `testcontainers`, `spring-modulith`. Υπάρχει `src/test/java/**/TestcontainersConfiguration.java`.
  - `--db h2 --access jdbc` → το pom δεν περιέχει `testcontainers`.
  - Ο φάκελος υπάρχει και δεν είναι άδειος → fail, και το προϋπάρχον αρχείο μένει ανέγγιχτο (Review Focus 3).
  - `--boot 9.9.9` → fail, και ο `DIR` δεν υπάρχει μετά (Review Focus 4).
  - `--db none --cqrs yes` → fail πριν από οποιαδήποτε κλήση δικτύου.
- [ ] **Step 2:** `bash tests/test_initializr.sh` → FAIL.
- [ ] **Step 3:** Υλοποίησε το script:
  - `curl -sS -f` POST στο `https://start.spring.io/starter.zip` με `type=maven-project`, `language=java`, `packaging=jar`
  - αποσυμπίεση σε `mktemp -d` και μετά `mv` στο `DIR`, ώστε ένα σφάλμα να μην αφήνει μισό project
  - σε HTTP σφάλμα, ξανακάνει το request χωρίς `-f` για να τυπώσει το JSON μήνυμα του Initializr
- [ ] **Step 4:** `bash tests/test_initializr.sh` → pass.
- [ ] **Step 5: Commit** `feat: download base project from start.spring.io`

---

### Task 4: Assets στο root, render template, checkstyle στο pom (`apply-assets.sh`)

**Files:**
- Create: `scripts/lib/template.sh`, `scripts/apply-assets.sh`, `assets/pom/checkstyle-plugin.xml`, `assets/vscode/settings.json`, `assets/vscode/extensions.json`, `assets/CLAUDE.md`, προσωρινό ελάχιστο `assets/AGENTS.md.tmpl` (το πλήρες έρχεται στο Task 5)
- Test: `tests/test_template.sh`, `tests/test_apply_assets.sh` (`# requires: network`)

**Interfaces:**
- Produces: `render_template TEMPLATE_FILE FLAG...` (στο `lib/template.sh`).
  - Τυπώνει το template.
  - Κρατάει blocks `<!-- if:FLAG -->…<!-- endif:FLAG -->` μόνο όταν το FLAG δόθηκε, και αφαιρεί πάντα τις γραμμές-markers.
  - Δεν υποστηρίζει nesting: nested block → exit ≠0.
  - Flags: `db cqrs modulith arch-clean arch-layered checkstyle openwiki`.
- Produces: `apply-assets.sh --project DIR --db X --access Y --arch Z --cqrs yes|no --modulith yes|no [--no-checkstyle] [--no-editorconfig] [--no-openwiki]`. Αποτέλεσμα στο root του `DIR`:
  - `lombok.config`, `AGENTS.md`, `CLAUDE.md` (μόνο `@AGENTS.md`) πάντα
  - `.editorconfig` εκτός αν `--no-editorconfig`
  - `checkstyle.xml` + plugin στο pom + `.vscode/settings.json` (`"java.checkstyle.configuration": "${workspaceFolder}/checkstyle.xml"`) εκτός αν `--no-checkstyle`
  - `.vscode/extensions.json` με recommendations `editorconfig.editorconfig`, `shengchen.vscode-checkstyle`, `vscjava.vscode-java-pack`
  - `openwiki/INSTRUCTIONS.md` + `.openwikiignore` εκτός αν `--no-openwiki`
  - tabs → 4 κενά σε όλα τα `src/**/*.java` (`expand -t 4`)
  - Javadoc `/** Entry point of the <Name> application. */` πάνω από την κλάση `*Application` στο `src/main`, αν λείπει
  - με βάση: `src/main/resources/db/changelog/db.changelog-master.yaml` (`databaseChangeLog: []`) και `spring.jpa.hibernate.ddl-auto=validate` στο `application.properties` όταν ACCESS=jpa

  Δεν αντικαθιστά υπάρχοντα αρχεία με διαφορετικό περιεχόμενο. Τα παραλείπει και τυπώνει `skip: <path> exists`.
- `assets/pom/checkstyle-plugin.xml`: `maven-checkstyle-plugin` (τελευταία έκδοση στο Maven Central) με dependency override `com.puppycrawl.tools:checkstyle` (τελευταία έκδοση που φορτώνει το `checkstyle.xml` του χρήστη χωρίς σφάλμα), execution `validate`/`check`, `configLocation`, `consoleOutput=true`, `failOnViolation=true`, `violationSeverity=warning`, `includeTestSourceDirectory=false`. Μπαίνει πριν από το πρώτο `</plugins>` του pom.

- [ ] **Step 1: Failing test** `tests/test_template.sh`: template με `A`, `<!-- if:db -->B<!-- endif:db -->`, `<!-- if:cqrs -->C<!-- endif:cqrs -->` (σε ξεχωριστές γραμμές).
  - `render_template t db` → `A\nB`
  - `render_template t` → `A`
  - κανένα `<!--` στην έξοδο
  - nested block → fail
- [ ] **Step 2: Failing test** `tests/test_apply_assets.sh`:
  - Σενάριο Α: `initializr.sh --db none` σε temp + `apply-assets.sh` →
    - `cmp` των τριών αρχείων του χρήστη με τα assets
    - `assert_contains pom.xml maven-checkstyle-plugin`
    - κανένα `\t` σε `src/**/*.java`
    - `CLAUDE.md` == `@AGENTS.md`
    - `JAVA_HOME=<jdk25> ./mvnw -q verify` → exit 0
  - Σενάριο Β: δεύτερη εκτέλεση `apply-assets.sh` → `grep -c maven-checkstyle-plugin pom.xml` == 1 και ένα μόνο Javadoc στο Application (Review Focus 5).
  - Σενάριο Γ: `--no-checkstyle --no-openwiki` → `assert_no_file checkstyle.xml`, `assert_no_file openwiki/INSTRUCTIONS.md`, `assert_not_contains pom.xml maven-checkstyle-plugin`.

  Το JDK 25 βρίσκεται από `$JAVA25_HOME`, αλλιώς από το `~/.sdkman/candidates/java/25*`. Αν δεν βρεθεί, το test αποτυγχάνει με μήνυμα.
- [ ] **Step 3:** Τρέξε τα δύο tests → FAIL.
- [ ] **Step 4:** Υλοποίησε τα `lib/template.sh`, `apply-assets.sh` και τα assets.
- [ ] **Step 5:** Τρέξε τα tests → pass. Αν το `./mvnw verify` βγάλει παραβάσεις checkstyle στον κώδικα του Initializr, διόρθωσέ τες στο `apply-assets.sh` (ντετερμινιστικά), όχι αλλάζοντας το `checkstyle.xml`.
- [ ] **Step 6: Commit** `feat: install project rules at root and wire checkstyle into maven`

---

### Task 5: Περιεχόμενο `AGENTS.md.tmpl` και OpenWiki (caveman)

**Files:**
- Modify: `assets/AGENTS.md.tmpl`
- Create: `assets/openwiki/INSTRUCTIONS.md`, `assets/openwikiignore`
- Test: επέκταση του `tests/test_template.sh`

**Interfaces:**
- Consumes: `render_template` (Task 4), flags του Task 4.

- [ ] **Step 1: Failing test:**
  - `render_template assets/AGENTS.md.tmpl` (χωρίς flags) → περιέχει `## Architecture`, `## Code style`, `## Documentation style`, `## Git commits`, `## Lombok`, και δεν περιέχει `Liquibase`, `CQRS`, `Modulith`.
  - Με `db cqrs modulith arch-clean checkstyle openwiki` → περιέχει `Liquibase`, `command/`, `query/`, `ModularityTests`, `checkstyle.xml`, `CheckStyle-IDEA`, `openwiki/`.
  - Με `arch-layered` → περιέχει `service`, δεν περιέχει `application/`.
- [ ] **Step 2:** Τρέξε → FAIL.
- [ ] **Step 3:** Γράψε το template στα αγγλικά (οι agents το διαβάζουν, και αγγλικά καταλαβαίνουν όλοι). Ενότητες:
  - **Architecture**: ένα block ανά αρχιτεκτονική, η δομή του spec 5.4 και «πώς προσθέτεις feature»
  - **Code style**: τήρηση `checkstyle.xml` και `.editorconfig` του root. Συχνότεροι κανόνες: Javadoc σε public τύπους με πρόταση που τελειώνει σε τελεία, σειρά imports STATIC → java → third-party, χωρίς `*` imports, γραμμή ≤160. `./mvnw verify` πριν από κάθε commit.
  - **Database** (`if:db`): σχήμα μόνο με νέο Liquibase changeset, ποτέ αλλαγή σε υπάρχον, `ddl-auto=validate`
  - **Configuration**: μόνο `application.properties`
  - **IDE setup** (`if:checkstyle`): IntelliJ, με εγκατάσταση του plugin CheckStyle-IDEA που δείχνει στο `checkstyle.xml` του root. VS Code, με τα προτεινόμενα extensions από το `.vscode/extensions.json`. Είναι το «README του project» για το IDE, όπως λέει το spec 5.6.
  - **Documentation style**: caveman
  - **Git commits** και **Lombok**: μόνο ο τίτλος και `_To be defined._`

  Το `openwiki/INSTRUCTIONS.md` περιγράφει ρητά το caveman ύφος, χωρίς αναφορά στο caveman skill:
  - σύντομες δηλωτικές προτάσεις
  - χωρίς εισαγωγές και γέμισμα
  - λίστες και πίνακες πριν από την πρόζα
  - τεχνικοί όροι και ονόματα κώδικα αυτούσια
  - ένα θέμα ανά σελίδα
  - παράδειγμα «σωστό/λάθος» με δύο γραμμές

  Το `openwikiignore` περιέχει `target/`, `.mvn/`, `mvnw*`, `*.log`, `.idea/`, `.vscode/`.
- [ ] **Step 4:** Τρέξε → pass.
- [ ] **Step 5: Commit** `feat: add AGENTS.md template and caveman-style openwiki instructions`

---

### Task 6: References για τον agent

**Files:**
- Create στο `skills/spring-rest-scaffold/references/`: `options.md`, `code-style.md`, `persistence.md`, `architecture-layered.md`, `architecture-clean.md`, `modulith.md`, `cqrs.md`

Κάθε αρχείο είναι αγγλικά, ≤150 γραμμές, ξεκινάει με «When to read this» και δίνει **συγκεκριμένα** ονόματα πακέτων και κλάσεων για το παράδειγμα. Το παράδειγμα είναι ένα feature `greeting` χωρίς βάση και ένα feature `note` (id, text, createdAt) με βάση.

- `options.md`: ο πίνακας επιλογών του spec 5.3, οι κανόνες συνδυασμών και τα ακριβή flags των `initializr.sh` / `apply-assets.sh`.
- `code-style.md`: κανόνες του `checkstyle.xml` που επηρεάζουν τη συγγραφή, με ένα σωστό παράδειγμα κλάσης (Javadoc, imports, annotations σε δική τους γραμμή, `final`/records), και ότι το Lombok δεν παρακάμπτει την ανάγκη για Javadoc σε τύπους.
- `persistence.md`: JPA και JDBC παραδείγματα για το `note`, πρώτο changeset (`001-create-note.yaml`) που προστίθεται στο master, Testcontainers με το `TestcontainersConfiguration` του Initializr (`@Import`), embedded βάσεις χωρίς αυτό, `@DataJpaTest`/`@DataJdbcTest`.
- `architecture-layered.md`: `web/`, `service/`, `repository/`, `config/`.
- `architecture-clean.md`: `domain/`, `application/<feature>/`, `infrastructure/`, `web/`. Ο κανόνας εξαρτήσεων (domain ← application ← infrastructure/web). Τα ports είναι interfaces στο `domain`/`application`. Χωρίς framework annotations στο `domain`, εκτός JPA entities που μένουν στο `infrastructure` ως ξεχωριστό persistence model.
- `modulith.md`: ένα top-level πακέτο ανά module, `ModularityTests` με `ApplicationModules.of(<App>.class).verify()`, η αρχιτεκτονική μέσα σε κάθε module, επικοινωνία με events.
- `cqrs.md`: `application/<feature>/command/` (`CreateNoteCommand` record + `CreateNoteHandler`) και `query/` (`GetNoteQuery` + `GetNoteHandler`). Οι handlers είναι Spring beans, χωρίς mediator. Ίδιο datasource.

- [ ] **Step 1:** Γράψε τα αρχεία.
- [ ] **Step 2:** Κάθε παράδειγμα κώδικα Java στα references μπαίνει σε προσωρινό `src/main/java` ενός project του Task 4 και περνάει το `./mvnw -q checkstyle:check`. Τρέξε το και κράτα την έξοδο.
- [ ] **Step 3:** `bash tests/validate-skill.sh skills/spring-rest-scaffold` → 0.
- [ ] **Step 4: Commit** `docs: add architecture, persistence and code-style references`

---

### Task 7: Πλήρες `SKILL.md` και `check-env.sh`

**Files:**
- Create: `scripts/check-env.sh`, `tests/test_check_env.sh`
- Modify: `skills/spring-rest-scaffold/SKILL.md`

**Interfaces:**
- Produces: `check-env.sh --java 25 [--needs-docker yes|no]`.
  - Ελέγχει `curl`, `unzip`, `jq`, `git`.
  - Ελέγχει ότι η major έκδοση του `${JAVA_HOME:-java στο PATH}` είναι ≥ `--java`.
  - Αν χρειάζεται Docker, ελέγχει `docker info`.
  - Exit 0, ή ≠0 με μία γραμμή ανά πρόβλημα και πρόταση διόρθωσης. Για τη Java: «set JAVA_HOME to a JDK ≥ 25, e.g. `export JAVA_HOME=$(ls -d ~/.sdkman/candidates/java/25*)`».

- [ ] **Step 1: Failing test** `tests/test_check_env.sh`. Με ψεύτικο `java` στο PATH που τυπώνει `openjdk version "21.0.2"` και κενό `JAVA_HOME`:
  - `check-env.sh --java 25` → fail και stdout περιέχει `JAVA_HOME`
  - με ψεύτικο `java` 25 → pass
  - με ψεύτικο `docker` που επιστρέφει 1 και `--needs-docker yes` → fail με `Docker`
- [ ] **Step 2:** Τρέξε → FAIL. **Step 3:** υλοποίηση. **Step 4:** pass.
- [ ] **Step 5:** Γράψε το `SKILL.md`.
  - Frontmatter: `name: spring-rest-scaffold`. `description` που λέει «Scaffold a new Spring Boot 4 REST API project with personal standards (Lombok, springdoc, Liquibase, checkstyle, Clean Architecture/layered, Modulith, CQRS). Use when the user asks to create, start or scaffold a new Spring Boot / REST API project.». `license: MIT`. `compatibility: Requires bash, curl, unzip, jq, git, JDK 25+, network access; Docker for non-embedded databases.`
  - Σώμα, βήματα με τη σειρά του spec 5.5:
    1. ερωτήσεις σε ένα μήνυμα με τα defaults, και επιβολή κανόνων συνδυασμών με εξήγηση
    2. `scripts/check-env.sh`
    3. `scripts/initializr.sh`
    4. `scripts/apply-assets.sh`
    5. ανάγνωση **μόνο** των σχετικών `references/`
    6. συγγραφή δομής και παραδείγματος με tests
    7. `./mvnw verify` μέχρι να περάσει, χωρίς ποτέ αλλαγή του `checkstyle.xml` ή παράκαμψη με `-Dcheckstyle.skip`
    8. `git init` και commit `chore: initial project scaffold`
    9. αν υπάρχει OpenWiki, η εντολή `openwiki --init` στον χρήστη
    10. τελική σύνοψη: επιλογές, αρχεία κανόνων στο root, IntelliJ οδηγία για CheckStyle-IDEA

    Κάθε script καλείται με διαδρομή σχετική με τον φάκελο του skill.
- [ ] **Step 6:** `bash tests/run.sh --offline` → όλα pass (μαζί με το validator του πραγματικού skill).
- [ ] **Step 7: Commit** `feat: add SKILL.md workflow and environment check`

---

### Task 8: `install.sh`

**Files:**
- Create: `install.sh`, `tests/test_install.sh`

**Interfaces:**
- Produces: `install.sh [--uninstall] [--target DIR]...`.
  - Default targets: `$HOME/.claude/skills` και `$HOME/.agents/skills`.
  - Δημιουργεί symlink `<target>/spring-rest-scaffold → <repo>/skills/spring-rest-scaffold` (απόλυτη διαδρομή).
  - Αν υπάρχει ήδη κάτι εκεί που δεν είναι δικό μας symlink → `skip` με μήνυμα, χωρίς αλλαγή.
  - `--uninstall` σβήνει μόνο symlinks που δείχνουν στο repo.

- [ ] **Step 1: Failing test** με `HOME=$(mktemp -d)`:
  - install → δύο symlinks που δείχνουν σωστά
  - δεύτερο install → ίδιο αποτέλεσμα, exit 0
  - προϋπάρχων πραγματικός φάκελος `~/.claude/skills/spring-rest-scaffold` → μένει ανέγγιχτος και η έξοδος περιέχει `skip`
  - `--uninstall` → symlinks σβησμένα, ο πραγματικός φάκελος παραμένει
- [ ] **Step 2:** FAIL. **Step 3:** υλοποίηση. **Step 4:** pass.
- [ ] **Step 5:** Επιβεβαίωσε τον φάκελο του Codex: διάβασε την τρέχουσα τεκμηρίωση skills του Codex. Αν διαβάζει άλλον φάκελο από το `~/.agents/skills`, πρόσθεσέ τον στα defaults και στο test. Σημείωσε το αποτέλεσμα στο README.
- [ ] **Step 6: Commit** `feat: add cross-agent install script`

---

### Task 9: README (διδακτικό)

**Files:**
- Create: `README.md` (ελληνικά)

Ενότητες:
- Τι είναι.
- Εγκατάσταση (`./install.sh`) και πού πάνε τα symlinks για κάθε εργαλείο.
- Πώς δουλεύει ένα skill: frontmatter, progressive disclosure, και το γιατί των `scripts/`, `references/`, `assets/`, με παραπομπή σε συγκεκριμένα αρχεία του repo.
- Πώς προσθέτεις νέα επιλογή: ποια αρχεία αλλάζουν (`options.sh`, test, `options.md`, template flag).
- Πώς τρέχεις τα tests (`tests/run.sh`, `--offline`, `JAVA25_HOME`).
- IntelliJ / VS Code.
- Μελλοντικά: κανόνες commits/Lombok, Gradle, πακετάρισμα ως Claude Code plugin.

- [ ] **Step 1:** Γράψε το README. Κάθε εντολή του να έχει τρέξει μία φορά σε αυτό το repo.
- [ ] **Step 2: Commit** `docs: add README explaining the skill and how to extend it`

---

### Task 10: End-to-end με πραγματικούς agents

**Files:**
- Create: `docs/e2e/RESULTS.md`

- [ ] **Step 1:** `./install.sh`
- [ ] **Step 2:** Για κάθε συνδυασμό, σε `mktemp -d` και με `JAVA_HOME` σε JDK 25, ζήτα από τον agent μη διαδραστικά (`claude -p "<prompt>"`) να στήσει το project με ρητές επιλογές στο prompt:
  - α. `--db none --arch clean`
  - β. `--db postgresql --access jpa --arch clean --cqrs yes --modulith yes`
  - γ. `--db h2 --access jdbc --arch layered`
- [ ] **Step 3:** Για κάθε project έλεγξε:
  - `./mvnw verify` → BUILD SUCCESS
  - root: `.editorconfig`, `checkstyle.xml`, `lombok.config`, `AGENTS.md`, `CLAUDE.md`
  - κανένα `application.yaml`/`.yml`
  - τα πακέτα αντιστοιχούν στο reference της αρχιτεκτονικής
  - στο (β) υπάρχει `ModularityTests` και περνάει
  - `git log --oneline` έχει ένα commit
- [ ] **Step 4:** Επανάλαβε το (α) με OpenCode (`opencode run "<prompt>"`), αν είναι εγκατεστημένο. Αν δεν είναι, κατέγραψέ το ως μη ελεγμένο.
- [ ] **Step 5:** Κατέγραψε στο `docs/e2e/RESULTS.md` για κάθε εκτέλεση: εργαλείο, συνδυασμός, αποτέλεσμα, ό,τι διορθώθηκε στο skill. Κάθε αποτυχία οδηγεί σε διόρθωση στο skill και σε επανάληψη του ίδιου συνδυασμού.
- [ ] **Step 6: Commit** `test: record end-to-end scaffold results`
