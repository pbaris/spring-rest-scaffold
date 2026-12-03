---
name: owasp-review
description: Review code in this project against the OWASP Top 10:2025 and the OWASP API Security Top 10:2023. Use for every code review, pull request review, security review or "review my changes" request, and before you call a change done.
---

# OWASP review

The checklist is `docs/security/owasp-checklist.md` in the project root. Read it first, every time.

## Steps

1. Find the scope: the diff of the change (`git diff`, the pull request) or the whole code base if asked.
   Read the changed files and the code they call, and the configuration
   (`src/main/resources/application*.properties`, `pom.xml` or `build.gradle.kts`).
2. Go through **all 20 items** of the checklist in order: A01 to A10, then API1 to API10.
   Do not skip an item because the change looks unrelated; say why it does not apply.
3. For each item write one line or a short block:
   - **Finding** (high, medium or low): `file:line`, what is wrong, how it can be abused, the fix.
   - **OK**: what you checked.
   - **Not applicable**: the reason.
4. Put the findings first, highest severity first, then the full list of 20 items.
5. If you are allowed to change code, fix the high findings, run the build (`./mvnw verify` or
   `./gradlew build`, see `AGENTS.md`) and check again.

## Report format

```text
Findings
- [high] API1:2023 Broken Object Level Authorization - NoteController.java:42 ...

Checklist
- A01:2025 Broken Access Control: OK - ...
- ...
- API10:2023 Unsafe Consumption of APIs: Not applicable - no calls to external APIs.
```
