# spring-rest-scaffold — Design

Ημερομηνία: 2026-12-02 · Κατάσταση: προς έγκριση

## 1. Σκοπός και γιατί

Ένα **Agent Skill** που στήνει νέο **Spring Boot REST API** project με τα προσωπικά standards του χρήστη.
Ο χρήστης λέει στον agent «νέο REST API project». Ο agent ρωτάει τις επιλογές και παράγει ένα project
που ξεκινάει πάντα με τα ίδια dependencies, τα ίδια αρχεία ρυθμίσεων και τους ίδιους κανόνες.

Γιατί:
- Να μη γίνεται κάθε φορά με το χέρι το ίδιο στήσιμο.
- Οι κανόνες (αρχιτεκτονική, code style, ύφος τεκμηρίωσης και αργότερα commits/Lombok) να **ζουν μέσα στο project**
  και να ισχύουν για κάθε agent που δουλεύει σε αυτό μετά, όχι μόνο τη στιγμή που στήνεται.
- Να δουλεύει σε όλα τα εργαλεία: Claude Code, OpenCode και όποιο άλλο υποστηρίζει Agent Skills.
- Ο χρήστης θέλει να **μάθει** πώς φτιάχνεται ένα skill. Τα αρχεία πρέπει να είναι ευανάγνωστα και να εξηγούν
  το «γιατί», όχι να είναι «μαγικά».

## 2. Στόχοι / Μη-στόχοι / Αντι-στόχοι

**Στόχοι**
- Ένα skill, γραμμένο μία φορά, που εγκαθίσταται global για όλα τα εργαλεία.
- Defaults: **Spring Boot 4** (τελευταία σταθερή 4.x) και **Java 25**. Οι ρυθμίσεις του Spring γράφονται σε
  **`application.properties`**, όχι σε YAML.
- Πάντα μέσα: `web`, `actuator`, `validation`, `springdoc` (Swagger UI), `lombok` + `lombok.config`, `AGENTS.md`.
- Οι κανόνες ισχύουν **σε όλη τη ζωή του project και μέσα στο IDE**, όχι μόνο στο setup. Όλα τα αρχεία κανόνων
  (`.editorconfig`, `checkstyle.xml`, `lombok.config`, `AGENTS.md`) μπαίνουν στο **root του project**, εκεί όπου
  τα βρίσκουν μόνα τους το IntelliJ, το VS Code, το Maven και οι agents.
- Επιλογές:
  - **βάση δεδομένων**: καμία (default) ή μία από αυτές που προσφέρει το Spring Initializr
  - **πρόσβαση στη βάση**: JPA ή JDBC (μόνο αν υπάρχει βάση). Το **Liquibase** μπαίνει αυτόματα.
  - **Spring Modulith**: ναι/όχι
  - **αρχιτεκτονική**: layered ή Clean Architecture (domain / application / infrastructure)
  - **CQRS**: ναι/όχι, ανά project (μόνο αν υπάρχει βάση)
  - **προαιρετικά αρχεία**: `.editorconfig`, `checkstyle.xml`, OpenWiki
- Ο κώδικας που παράγεται, και αυτός που θα γράφεται αργότερα, ακολουθεί το `checkstyle.xml` και το `.editorconfig`
  του χρήστη.
- OpenWiki ρυθμισμένο ώστε η τεκμηρίωση να γράφεται σε caveman ύφος.

**Μη-στόχοι (v1)**
- Μόνο Maven. Gradle ίσως αργότερα.
- Δεν προσθέτει features σε υπάρχον project. Μόνο στήσιμο νέου.
- Δεν παράγει business κώδικα πέρα από ένα ελάχιστο παράδειγμα που δείχνει τη δομή.
- Δεν γράφουμε δικό μας Initializr. Η βάση έρχεται από το start.spring.io.
- Κανόνες για git commits και για τη χρήση του Lombok: **επόμενη φάση**. Στο `AGENTS.md` μένει έτοιμη, κενή ενότητα.

**Αντι-στόχοι (αποτυχία ακόμα κι αν «δουλεύει»)**
- Το νέο project να μη χτίζει ή να μην περνάει με την πρώτη το `./mvnw verify` (μαζί με το checkstyle).
- Οι κανόνες να υπάρχουν μόνο στο skill και να χάνονται μετά το στήσιμο.
- Το IDE να μορφοποιεί τον κώδικα διαφορετικά από ό,τι ελέγχει το checkstyle στο build.
- Να εξαρτάται από feature συγκεκριμένου εργαλείου και να σπάει σε OpenCode.
- Το caveman ύφος να απαιτεί να είναι εγκατεστημένο το caveman skill.
- Επιτρεπτοί συνδυασμοί που δεν δένουν: CQRS χωρίς βάση, ή Modulith με layered στο πάνω επίπεδο.

## 3. Περιορισμοί (από έρευνα)

- **Agent Skills spec** (agentskills.io): φάκελος `<name>/SKILL.md`. Υποχρεωτικά: `name` (πεζά/ψηφία/παύλες,
  ίδιο με τον φάκελο) και `description` (≤1024 χαρακτήρες, τι κάνει και πότε χρησιμοποιείται). Προαιρετικοί υποφάκελοι
  `scripts/`, `references/`, `assets/`. Το `SKILL.md` μένει κάτω από 500 γραμμές και οι αναφορές του είναι ένα επίπεδο βάθος.
- **Φορητότητα**: στο frontmatter μόνο `name`, `description`, `license`, `compatibility`, `metadata`.
- **Φάκελοι εγκατάστασης**: Claude Code `~/.claude/skills/` (επιβεβαιωμένο). OpenCode `~/.config/opencode/skills/`
  και επίσης `~/.claude/skills/` και `~/.agents/skills/` (επιβεβαιωμένο). Codex `~/.agents/skills/` (**ανεπιβεβαίωτο**, ελέγχεται στην υλοποίηση).
- **OpenWiki**: CLI σε Node 22+. Οδηγίες ύφους στο `openwiki/INSTRUCTIONS.md`, που δεν ξαναγράφεται. Προαιρετικά
  `.openwikiignore`. Στο `AGENTS.md` πειράζει μόνο το block ανάμεσα σε `<!-- OPENWIKI:START/END -->`.
  Ενημερώνει το `CLAUDE.md` μόνο αν υπάρχει ήδη. Το `--init` θέλει API key ή integration με agent.
- **Spring Initializr**: `https://start.spring.io/starter.zip` με `type=maven-project, language, bootVersion,
  javaVersion, groupId, artifactId, name, packageName, dependencies`. Οι διαθέσιμες βάσεις, τα IDs των dependencies,
  οι εκδόσεις Boot και Java διαβάζονται **δυναμικά** από το `https://start.spring.io/metadata/client`.
  Έτσι οι επιλογές είναι πάντα ίδιες με του Initializr. Αν δοθεί `testcontainers` μαζί με driver βάσης, το Initializr
  παράγει μόνο του `TestcontainersConfiguration` με `@ServiceConnection`.
- **checkstyle.xml του χρήστη**: βασίζεται στο Google style αλλά με εσοχή 4, γραμμή 160, σειρά imports
  STATIC → JAVA → THIRD_PARTY. Απαιτεί **Javadoc σε κάθε public/protected τύπο** (`MissingJavadocType`), ενώ
  `SummaryJavadoc` και `JavadocParagraph` ελέγχουν και τη μορφή του. Χρησιμοποιεί πρόσφατα modules (`AvoidModuleImport`,
  `COMPACT_COMPILATION_UNIT`, `JavadocMissingLeadingAsterisk`), οπότε χρειάζεται πρόσφατη έκδοση Checkstyle.
  Ο κώδικας του Initializr (π.χ. η κλάση `*Application`, το test) **δεν** περνάει όπως είναι και πρέπει να διορθωθεί.

## 4. Προσεγγίσεις

| | Προσέγγιση | Υπέρ | Κατά |
|---|---|---|---|
| A | Μόνο οδηγίες: ο agent γράφει τα πάντα | ευέλικτο, γρήγορο να ξεκινήσει | κάθε φορά βγαίνει διαφορετικό, μπορεί να ξεχάσει πράγματα |
| **B** | **Υβριδικό: Initializr για τη βάση, αυτούσια αρχεία από `assets/`, ο agent γράφει μόνο τη δομή με οδηγό τα `references/`** | σταθερό όπου μετράει, ευέλικτο όπου χρειάζεται, διδακτικό | θέλει δίκτυο για το start.spring.io |
| C | Script-generator που τα κάνει όλα | απόλυτα ντετερμινιστικό | κάθε επιλογή είναι κώδικας, ουσιαστικά δικός μας Initializr |

**Ο χρήστης επέλεξε το B.**

## 5. Ο σχεδιασμός

### 5.1 Δομή του repo

```
spring-rest-scaffold/                     ← git repo
├── README.md                             ← τι είναι, εγκατάσταση, πώς δουλεύει (διδακτικό)
├── install.sh                            ← symlinks του skill στους φακέλους των εργαλείων
├── docs/specs/                           ← αυτό το έγγραφο
└── skills/
    └── spring-rest-scaffold/             ← το skill (όνομα = φάκελος)
        ├── SKILL.md                      ← ροή: ερωτήσεις → Initializr → assets → δομή → έλεγχος → git
        ├── references/                   ← ο agent τα διαβάζει μόνο αν ισχύουν
        │   ├── options.md                ← επιλογές, defaults, κανόνες συνδυασμών, επιλογή → dependency IDs
        │   ├── code-style.md             ← πώς γράφεται κώδικας που περνάει το checkstyle (Javadoc, imports, …)
        │   ├── persistence.md            ← JPA/JDBC, Liquibase, Testcontainers
        │   ├── architecture-layered.md
        │   ├── architecture-clean.md     ← domain / application / infrastructure (+ web)
        │   ├── modulith.md
        │   └── cqrs.md
        ├── scripts/
        │   └── initializr.sh             ← κατεβάζει και αποσυμπιέζει από start.spring.io
        └── assets/                       ← αντιγράφονται αυτούσια ή σχεδόν
            ├── editorconfig              ← το αρχείο του χρήστη, αυτούσιο → .editorconfig στο root
            ├── checkstyle.xml            ← το αρχείο του χρήστη, αυτούσιο → root
            ├── lombok.config             ← το αρχείο του χρήστη, αυτούσιο (πάντα μέσα) → root
            ├── vscode/                   ← settings.json, extensions.json → .vscode/
            ├── AGENTS.md.tmpl
            ├── openwiki/INSTRUCTIONS.md  ← caveman ύφος, γραμμένο ρητά
            └── openwikiignore
```

Το repo και το skill έχουν το ίδιο όνομα. Το skill είναι στο `skills/` ώστε το repo να γίνει αργότερα και Claude Code plugin
χωρίς αλλαγή δομής.

### 5.2 Εγκατάσταση (`install.sh`)

Δημιουργεί symlinks του `skills/spring-rest-scaffold` στα `~/.claude/skills/` και `~/.agents/skills/`.
Αυτό καλύπτει Claude Code, OpenCode και, αν επιβεβαιωθεί, Codex. Κάθε αλλαγή στο repo ισχύει αμέσως.
Είναι idempotent, έχει `--uninstall` και δεν πειράζει ποτέ κάτι που δεν είναι δικό του symlink.

### 5.3 Επιλογές και συνδυασμοί

| Επιλογή | Τιμές | Default | Κανόνας |
|---|---|---|---|
| groupId / artifactId / name / package | ελεύθερα | από το όνομα | |
| Boot version | από metadata | τελευταία σταθερή **4.x** | |
| Java version | από metadata | **25** | |
| Βάση | `none` + όσες βάσεις έχει το Initializr | `none` | |
| Πρόσβαση | `jpa` / `jdbc` | `jpa` | μόνο αν βάση ≠ none |
| Modulith | ναι/όχι | όχι | |
| Αρχιτεκτονική | `layered` / `clean` | `clean` | με Modulith: εφαρμόζεται **μέσα σε κάθε module** |
| CQRS | ναι/όχι | όχι | **απαγορεύεται** αν βάση = none |
| editorconfig / checkstyle / openwiki | ναι/όχι | όλα ναι | |

Αν ο χρήστης ζητήσει μη επιτρεπτό συνδυασμό, ο agent εξηγεί γιατί δεν γίνεται και ρωτάει ξανά.

### 5.4 Αρχιτεκτονικές

**Layered**: `web` (controllers, DTOs) → `service` → `repository` (αν υπάρχει βάση), συν `config`.

**Clean Architecture**: μία Maven μονάδα με πακέτα (όχι multi-module):
- `domain`: entities, value objects, domain events, interfaces repositories. Δεν εξαρτάται από τίποτα.
- `application`: use cases ανά feature. Με CQRS χωρίζεται σε `command/` και `query/` handlers.
  Εξαρτάται μόνο από το `domain`.
- `infrastructure`: υλοποιήσεις repositories (JPA/JDBC), εξωτερικά συστήματα, config.
- `web`: REST controllers, request/response DTOs, χειρισμός σφαλμάτων (ProblemDetail). Καλεί το `application`.

Πηγή έμπνευσης είναι τα .NET παραδείγματα του χρήστη (ardalis/CleanArchitecture, amantinband/clean-architecture):
οργάνωση ανά feature μέσα στο `application`, ξεχωριστό API layer. Δεν αντιγράφονται .NET μοτίβα (π.χ. MediatR).
Οι handlers είναι απλά Spring beans.

**Modulith**: ένα top-level πακέτο ανά module (π.χ. `com.acme.app.orders`). Μέσα σε κάθε module εφαρμόζεται
η επιλεγμένη αρχιτεκτονική. Ένα `ModularityTests` (`ApplicationModules.of(...).verify()`) ελέγχει τα όρια των modules.

**CQRS**: ξεχωριστά command και query handlers στο ίδιο datasource. Χωριστά read models: όχι στην v1.

### 5.5 Ροή του skill (SKILL.md)

1. **Ερωτήσεις**: όλες μαζί, με τα defaults συμπληρωμένα, ώστε ο χρήστης να απαντήσει «ok» ή να αλλάξει ό,τι θέλει.
   Οι λίστες με βάσεις και εκδόσεις έρχονται από το metadata του Initializr.
2. **Βάση**: το `scripts/initializr.sh` καλεί το start.spring.io με τα dependencies από το `options.md`.
   Πάντα: `web, actuator, validation, lombok`. Με βάση: driver, `data-jpa|data-jdbc`, `liquibase`, `testcontainers`.
   Με Modulith: `modulith`. Το springdoc υπάρχει στον Initializr ως `springdoc-openapi` και μπαίνει πάντα.
   Τα `testcontainers` μπαίνουν μόνο για βάσεις που τρέχουν σε container. Οι embedded βάσεις (`h2`, `hsql`, `derby`)
   δεν τα χρειάζονται. Η `sqlite` δεν προσφέρεται, γιατί δεν υποστηρίζεται καλά από Hibernate και Liquibase.
3. **Assets**: αντιγραφή των επιλεγμένων αρχείων **στο root του project**. Το `lombok.config` μπαίνει πάντα.
   Αν επιλεγεί checkstyle, προστίθεται `maven-checkstyle-plugin` στη φάση `validate`, με
   `configLocation=${project.basedir}/checkstyle.xml` και `failOnViolation=true`, ώστε οι παραβάσεις να σπάνε το build.
   Το IDE και το Maven διαβάζουν **το ίδιο αρχείο**, οπότε δεν υπάρχει δεύτερο αντίγραφο που να ξεφεύγει.
4. **Δομή**: ο agent διαβάζει μόνο τα references που ισχύουν. Δημιουργεί τα πακέτα και ένα ελάχιστο παράδειγμα:
   ένα feature με endpoint, use case και, αν υπάρχει βάση, entity, repository και Liquibase changeset.
   Όλο το παράδειγμα συνοδεύεται από tests.
5. **Persistence**: `db/changelog/db.changelog-master.yaml` και, στο `application.properties`,
   `spring.jpa.hibernate.ddl-auto=validate`. Όλες οι ρυθμίσεις του Spring (datasource, actuator, springdoc)
   γράφονται στο `application.properties`. Το YAML αφορά μόνο το changelog του Liquibase, που δεν είναι ρύθμιση του Spring.
   Τα tests τρέχουν με **Testcontainers** (πραγματική βάση σε Docker). Αν δεν υπάρχει Docker, ο agent το λέει
   καθαρά και δεν το παρουσιάζει σαν επιτυχία.
6. **Διόρθωση για checkstyle**: Javadoc και format στον κώδικα που έφτιαξε ο Initializr.
7. **Έλεγχος**: `./mvnw verify` πρέπει να περάσει. Ο agent δεν δηλώνει ότι τελείωσε πριν περάσει.
8. **git**: `git init` και ένα αρχικό commit.
9. **OpenWiki**: μπαίνουν τα `openwiki/INSTRUCTIONS.md` και `.openwikiignore`. Το `openwiki --init` δεν τρέχει
   αυτόματα. Ο agent λέει στον χρήστη την εντολή.

### 5.6 Κανόνες που μένουν στο project

Όλα στο **root του project**, ώστε να ισχύουν για ανθρώπους, IDE, build και agents:

| Αρχείο | Ποιος το διαβάζει |
|---|---|
| `.editorconfig` | IntelliJ (εγγενώς, μαζί με τις ρυθμίσεις `ij_*`), VS Code (με το extension EditorConfig), οι περισσότεροι editors |
| `checkstyle.xml` | Maven (`verify`), IntelliJ (plugin CheckStyle-IDEA), VS Code (extension «Checkstyle for Java») |
| `lombok.config` | ο compiler του Lombok, σε κάθε IDE και στο Maven |
| `AGENTS.md` / `CLAUDE.md` | οι agents |
| `.vscode/settings.json`, `.vscode/extensions.json` | VS Code: δείχνει στο `checkstyle.xml` του root και προτείνει τα extensions |

Για το IntelliJ δεν μπαίνει τίποτα στο `.idea/`, γιατί είναι συνήθως στο `.gitignore`. Το README του project
λέει σε μία γραμμή να εγκατασταθεί το CheckStyle-IDEA και να δείξει στο `checkstyle.xml` του root.

Αναλυτικά:

- `AGENTS.md` με τις ενότητες:
  - αρχιτεκτονική και πώς προσθέτεις νέο feature/module
  - code style: τήρηση checkstyle και editorconfig, σύνοψη των κανόνων που «πιάνουν» συχνότερα (Javadoc, σειρά imports)
  - βάση: αλλαγές σχήματος μόνο με Liquibase changeset
  - ύφος τεκμηρίωσης (caveman)
  - `## Git commits` και `## Lombok`: κενές, για την επόμενη φάση
  
  Χτίζεται από template και κρατάει μόνο τις ενότητες που ισχύουν.
- `CLAUDE.md`: μόνο η γραμμή `@AGENTS.md`. Μπαίνει πριν από το OpenWiki.
- `openwiki/INSTRUCTIONS.md`: caveman ύφος γραμμένο ρητά (σύντομες προτάσεις, χωρίς γέμισμα, λίστες,
  ο τεχνικός όρος αυτούσιος).

## 6. Αποφάσεις του builder (για έλεγχο από τον χρήστη)

- Default αρχιτεκτονική είναι η `clean`. Το REST layer λέγεται `web` και είναι 4ο πακέτο δίπλα στα domain/application/infrastructure.
- Clean Architecture σε ένα Maven module με πακέτα, όχι multi-module.
- Το checkstyle σπάει το build (`failOnViolation`) όταν επιλέγεται.
- Testcontainers για τα tests όταν υπάρχει βάση (θέλει Docker).
- CQRS χωρίς ξεχωριστά read models στην v1.
- Το `openwiki --init` δεν τρέχει αυτόματα.
- Για το VS Code μπαίνουν `.vscode/settings.json` και `extensions.json`. Για το IntelliJ υπάρχει μόνο οδηγία στο README, όχι αρχεία στο `.idea/`.
- Το changelog του Liquibase μένει σε YAML. Ο κανόνας «properties, όχι YAML» αφορά μόνο τις ρυθμίσεις του Spring.
- Το springdoc έρχεται από τον Initializr (`springdoc-openapi`), οπότε η έκδοσή του είναι πάντα συμβατή με το Boot.

## 7. Αφήνονται στον builder

- Η ακριβής διατύπωση του SKILL.md και των references.
- Το περιεχόμενο του παραδείγματος, αρκεί να είναι ελάχιστο, να περνάει checkstyle και tests.
- Οι εκδόσεις του Checkstyle και του springdoc, αρκεί να υποστηρίζουν τα modules του `checkstyle.xml` και την έκδοση του Boot.
- bash ή απευθείας `curl` + `unzip` στο `initializr.sh`.
- Ο τρόπος επαλήθευσης του skill: δοκιμαστικά projects σε βασικούς συνδυασμούς.
