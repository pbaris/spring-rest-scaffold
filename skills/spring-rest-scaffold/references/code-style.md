# Code style

When to read this: always, before writing any Java code. The project's `checkstyle.xml` fails the build on any
violation, so write code that passes it the first time.

## Rules that matter most

- 4 spaces, no tabs. Max line length 160.
- **Javadoc on every public or protected type** (class, record, interface, enum, annotation). Lombok does not
  change this. The first sentence starts with a capital letter and ends with a period. A one-line Javadoc is fine:
  `/** Creates notes. */`
- Javadoc on public methods is optional, but when present: no empty `@param`/`@return` descriptions, tags in the
  order `@param`, `@return`, `@throws`.
- Imports: static imports first, then `java.*`/`javax.*`, then everything else. Alphabetical in each group,
  one blank line between groups. No `*` imports. No unused imports.
- Annotations on types, methods and constructors each go on their own line.
- Braces on every `if`/`else`/`for`/`while`/`do`, even one-liners.
- Every `switch` has a `default`.
- Long expressions wrap **before** the operator (`+`, `&&`, `.`) and after the comma.
- `TODO:` exactly like that (upper case, colon).
- Names: `camelCase` members and parameters (at least 2 chars, no single letters except lambdas/catch `_`),
  `PascalCase` types, `UPPER_SNAKE` constants. Abbreviations at most 4 capitals in a row (`HttpUrl`, not `HTTPURL`).
- Overloaded methods next to each other. Constructors grouped together.
- Declare a local variable close to its first use.

## Example

```java
package com.acme.app.note.web;

import static org.springframework.http.HttpStatus.CREATED;

import java.util.UUID;

import com.acme.app.note.application.CreateNote;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** REST endpoints for notes. */
@RestController
@RequestMapping("/api/notes")
@RequiredArgsConstructor
public class NoteController {

    private final CreateNote createNote;

    /**
     * Creates a note.
     *
     * @param request the note text
     * @return the id of the new note
     */
    @PostMapping
    @ResponseStatus(CREATED)
    public UUID create(@Valid @RequestBody CreateNoteRequest request) {
        return createNote.handle(request.text());
    }
}
```

## Lombok

- Prefer records for DTOs, commands and queries.
- Use `@RequiredArgsConstructor` for constructor injection of `final` fields.
- `lombok.config` copies `@Qualifier` and `@Value` to generated constructors, so they work on fields.
- Avoid `@Data` on JPA entities (broken `equals`/`hashCode`). Use `@Getter` and a protected no-args constructor.
