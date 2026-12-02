# CQRS

When to read this: the user chose `--cqrs yes` (always with a database).

## Layout

Inside `application/<feature>/` (clean) or `service/<feature>/` (layered):

```
command/   CreateNoteCommand (record) + CreateNoteHandler
query/     GetNoteQuery (record) + GetNoteHandler + NoteView (record)
```

- Commands change state and return at most an id. Queries return data and never change state.
- Handlers are plain Spring beans with one public method `handle(...)`. No mediator, no command bus.
- Command handlers use `@Transactional`; query handlers use `@Transactional(readOnly = true)`.
- Same datasource for both sides. No separate read models in this version.
- Controllers inject the handlers they need directly.

## Example

```java
package com.acme.app.application.note.command;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * Request to create a note.
 *
 * @param text the note text
 */
public record CreateNoteCommand(@NotBlank @Size(max = 500) String text) {
}
```

```java
package com.acme.app.application.note.query;

import java.util.Optional;
import java.util.UUID;

import com.acme.app.domain.note.NoteRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Loads a single note. */
@Service
@RequiredArgsConstructor
public class GetNoteHandler {

    private final NoteRepository notes;

    /**
     * Finds a note by id.
     *
     * @param query the note id
     * @return the note, if it exists
     */
    @Transactional(readOnly = true)
    public Optional<NoteView> handle(GetNoteQuery query) {
        return notes.findById(query.id()).map(NoteView::from);
    }
}
```

```java
package com.acme.app.application.note.query;

import java.util.UUID;

/**
 * Asks for one note.
 *
 * @param id the note id
 */
public record GetNoteQuery(UUID id) {
}
```
