# spring-rest-scaffold

Ένα **Agent Skill** που στήνει νέο Spring Boot 4 REST API με τα δικά μου standards.
Δουλεύει σε Claude Code, OpenCode, Codex και σε όποιο εργαλείο ακολουθεί το [Agent Skills spec](https://agentskills.io).

Λες στον agent «φτιάξε μου νέο Spring Boot REST API». Εκείνος:

1. σε ρωτάει τις επιλογές (βάση, Modulith, αρχιτεκτονική, CQRS, …)
2. κατεβάζει τη βάση από το [start.spring.io](https://start.spring.io)
3. βάζει τους κανόνες στο root του project (`AGENTS.md`, `checkstyle.xml`, `.editorconfig`, `lombok.config`)
4. γράφει τη δομή και ένα μικρό παράδειγμα με tests
5. τρέχει `./mvnw verify` και κάνει το πρώτο commit

## Εγκατάσταση

```bash
./install.sh
```

Δημιουργεί symlinks προς το `skills/spring-rest-scaffold`:

| Φάκελος | Ποιος τον διαβάζει |
|---|---|
| `~/.claude/skills/` | Claude Code, OpenCode |
| `~/.agents/skills/` | OpenCode, Codex |

Επειδή είναι symlinks, κάθε αλλαγή στο repo ισχύει αμέσως. Αφαίρεση: `./install.sh --uninstall`.
Άλλος φάκελος: `./install.sh --target <dir>`.

> Για το Codex, ο φάκελος `~/.agents/skills` προέρχεται από τη σελίδα «Build skills» της OpenAI και δεν έχει
> δοκιμαστεί ακόμα στην πράξη.

Προαπαιτούμενα: `bash`, `curl`, `unzip`, `jq`, `git`, JDK 25+. Docker μόνο για βάσεις που δεν είναι embedded.

## Πώς δουλεύει ένα skill

Ένα skill είναι απλώς ένας φάκελος με ένα `SKILL.md`. Ο agent δεν τα διαβάζει όλα από την αρχή. Η φόρτωση
γίνεται σε τρία επίπεδα (*progressive disclosure*):

1. **Frontmatter** (`name`, `description`): φορτώνεται πάντα, σε κάθε συνεδρία. Από το `description`
   ο agent αποφασίζει **πότε** να χρησιμοποιήσει το skill, άρα πρέπει να λέει τι κάνει και πότε.
2. **Σώμα του `SKILL.md`**: φορτώνεται μόνο όταν ενεργοποιηθεί το skill. Περιέχει τη ροή βήμα-βήμα.
3. **Αρχεία δίπλα του**: διαβάζονται μόνο όταν το λέει το `SKILL.md`.

Τα αρχεία δίπλα στο `SKILL.md` χωρίζονται σε τρεις φακέλους, ανάλογα με το **ποιος** κάνει τη δουλειά:

| Φάκελος | Τι περιέχει | Γιατί έτσι |
|---|---|---|
| `scripts/` | bash scripts: επιλογές → dependencies, λήψη από Initializr, αντιγραφή κανόνων, checkstyle στο pom | Ό,τι πρέπει να βγαίνει **πάντα ίδιο** δεν το αφήνουμε στην κρίση του agent. Τα scripts έχουν tests. |
| `references/` | οδηγοί για αρχιτεκτονική, persistence, Modulith, CQRS, code style | Ό,τι θέλει **κρίση** το γράφει ο agent, με αυτούς ως οδηγό. Διαβάζει μόνο όσους ισχύουν, για να μη γεμίζει η μνήμη του. |
| `assets/` | αρχεία που αντιγράφονται αυτούσια: `checkstyle.xml`, `.editorconfig`, `lombok.config`, templates | Οι κανόνες μένουν **στο project** και ισχύουν και μετά το στήσιμο. |

Για φορητότητα, το frontmatter έχει μόνο τα πεδία του κοινού spec (`name`, `description`, `license`,
`compatibility`, `metadata`). Πεδία μόνο για Claude Code (π.χ. `allowed-tools`) θα έσπαγαν σε άλλα εργαλεία.
Ο έλεγχος γίνεται από το `tests/validate-skill.sh`.

## Τι μένει στο παραγόμενο project

| Αρχείο (root) | Ποιος το διαβάζει |
|---|---|
| `AGENTS.md` | όλοι οι agents: αρχιτεκτονική, code style, βάση, ύφος τεκμηρίωσης |
| `CLAUDE.md` | Claude Code· περιέχει μόνο `@AGENTS.md` |
| `checkstyle.xml` | Maven (σπάει το build), IntelliJ (CheckStyle-IDEA), VS Code (Checkstyle for Java) |
| `.editorconfig` | IntelliJ (εγγενώς), VS Code (extension EditorConfig) |
| `lombok.config` | ο compiler του Lombok |
| `.vscode/` | ρυθμίσεις και προτεινόμενα extensions για VS Code |
| `openwiki/INSTRUCTIONS.md` | το [OpenWiki](https://docs.langchain.com/oss/openwiki/overview): λιτό (caveman) ύφος τεκμηρίωσης |

## Πώς προσθέτεις νέα επιλογή

Παράδειγμα: επιλογή «Flyway αντί για Liquibase».

1. `tests/test_options.sh`: γράψε πρώτα το test για τα νέα dependencies και τους κανόνες.
2. `skills/spring-rest-scaffold/scripts/lib/options.sh`: `validate_options` και `deps_for`.
3. `scripts/initializr.sh` και `scripts/apply-assets.sh`: το νέο flag.
4. `assets/AGENTS.md.tmpl`: ένα block `<!-- if:flyway -->…<!-- endif:flyway -->` αν αλλάζουν οι κανόνες.
5. `references/options.md` και, αν χρειάζεται, νέο reference που αναφέρεται από το `SKILL.md`.
6. `tests/run.sh`.

## Tests

```bash
tests/run.sh --offline     # γρήγορα, χωρίς δίκτυο
tests/run.sh               # όλα: κατεβάζει projects και τρέχει Maven
```

Τα tests με δίκτυο χρειάζονται JDK 25: ορίζεται με `JAVA25_HOME`, αλλιώς βρίσκεται αυτόματα από το sdkman.
Το `tests/test_references.sh` ελέγχει ότι κάθε παράδειγμα Java στα references περνάει το checkstyle, γιατί
ο agent τα αντιγράφει.

## Μελλοντικά

- Κανόνες για git commits και Lombok (στο `AGENTS.md` υπάρχουν ήδη κενές ενότητες).
- Gradle.
- Πακετάρισμα και ως Claude Code plugin (`.claude-plugin/plugin.json`). Η δομή `skills/` είναι ήδη έτοιμη γι' αυτό.

## Τεκμηρίωση σχεδιασμού

- [Design](docs/specs/2026-12-02-spring-rest-scaffold-design.md)
- [Implementation plan](docs/superpowers/plans/2026-12-02-spring-rest-scaffold.md)
