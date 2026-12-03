# Clean Architecture

When to read this: the user chose `--arch clean`. With Modulith, apply this inside each module (see `modulith.md`).

## Layout

One build module, layers as packages, organised by feature:

```
com.acme.app
├── domain/<feature>/              entities, value objects, domain events, repository ports (interfaces)
├── application/<feature>/         use cases (one class per use case); depends only on domain
├── infrastructure/<feature>/      adapters: repository implementations, persistence models, external clients
├── infrastructure/config/         Spring configuration
└── web/<feature>/                 REST controllers, request/response DTOs
```

Dependency rule: `web` → `application` → `domain` ← `infrastructure`. Nothing depends on `web` or `infrastructure`.

- `domain`: plain Java. No Spring, no JPA annotations. Validate invariants in constructors/factories.
- `application`: use cases are `@Service` beans with one public method `handle(...)`. Transactions start here
  (`@Transactional`). Talk to persistence only through ports declared in `domain`.
- `infrastructure`: implements the ports. JPA entities live here as a separate persistence model and are mapped
  to/from domain objects. This keeps JPA out of `domain`.
- `web`: maps HTTP to use cases. Request/response DTOs are records with Bean Validation. Errors are
  `ProblemDetail` (RFC 9457):
  - with error handling (`--error-handling yes`, the default): a use case throws its own exception from
    `application/<feature>/`, e.g. `NoteNotFoundException` with `@ResponseStatus(NOT_FOUND)`; the starter
    turns it into the response (see "Errors" in `AGENTS.md`). No `@RestControllerAdvice`, no
    `ResponseStatusException`.
  - without it: `spring.mvc.problemdetails.enabled=true` is already set, so throwing
    `ResponseStatusException(NOT_FOUND, ...)` is enough. Add an `@RestControllerAdvice` only for custom mappings.

## The example to generate

Without a database: feature `greeting`.

- `application/greeting/GetGreeting` — returns `"Hello, <name>!"`.
- `web/greeting/GreetingController` — `GET /api/greetings?name=World` → `{"message":"Hello, World!"}`.
- Tests: unit test for `GetGreeting`, `@WebMvcTest` for the controller.

With a database: feature `note` (`id UUID`, `text String` max 500, `createdAt Instant`).

- `domain/note/Note` (record or final class), `domain/note/NoteRepository` (port: `save`, `findById`).
- `application/note/CreateNote`, `application/note/GetNote` (or command/query handlers with CQRS, see `cqrs.md`).
- `infrastructure/note/` — adapter implementing `NoteRepository` (see `persistence.md`).
- `web/note/NoteController` — `POST /api/notes`, `GET /api/notes/{id}` (404 as ProblemDetail; with error
  handling from `application/note/NoteNotFoundException`).
- Tests: unit tests for use cases, `@WebMvcTest` for the controller, a persistence test for the adapter.

## Example port and use case

```java
package com.acme.app.domain.note;

import java.util.Optional;
import java.util.UUID;

/** Stores and loads notes. Implemented in infrastructure. */
public interface NoteRepository {

    Note save(Note note);

    Optional<Note> findById(UUID id);
}
```

```java
package com.acme.app.application.note;

import java.util.UUID;

import com.acme.app.domain.note.Note;
import com.acme.app.domain.note.NoteRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Creates a new note. */
@Service
@RequiredArgsConstructor
public class CreateNote {

    private final NoteRepository notes;

    /**
     * Creates a note with the given text.
     *
     * @param text the note text
     * @return the id of the new note
     */
    @Transactional
    public UUID handle(String text) {
        return notes.save(Note.create(text)).id();
    }
}
```
