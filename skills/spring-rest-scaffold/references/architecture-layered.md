# Layered architecture

When to read this: the user chose `--arch layered`. With Modulith, apply this inside each module (see `modulith.md`).

## Layout

```
com.acme.app
├── web/          REST controllers, request/response DTOs (errors → ProblemDetail, see below)
├── service/      business logic, @Transactional
├── repository/   Spring Data repositories (only with a database)
├── domain/       entities (only with a database)
└── config/       Spring configuration
```

Calls go down only: `web` → `service` → `repository`. Controllers never call repositories.

Errors are `ProblemDetail` (RFC 9457). With error handling (`--error-handling yes`, the default) a service throws
its own exception from `service/`, e.g. `NoteNotFoundException` with `@ResponseStatus(NOT_FOUND)`, and the
starter turns it into the response (see "Errors" in `AGENTS.md`); no `@RestControllerAdvice`, no
`ResponseStatusException`. Without it, throw `ResponseStatusException(NOT_FOUND, ...)`
(`spring.mvc.problemdetails.enabled=true` is already set).
Entities never leave the service layer: controllers return DTOs (records).

## The example to generate

Without a database: `service/GreetingService` + `web/GreetingController`
(`GET /api/greetings?name=World` → `{"message":"Hello, World!"}`), with a unit test and a `@WebMvcTest`.

With a database: `domain/Note` (JPA entity or JDBC aggregate, see `persistence.md`), `repository/NoteRepository`,
`service/NoteService` (`create`, `get`), `web/NoteController` (`POST /api/notes`, `GET /api/notes/{id}`, 404 as
ProblemDetail), with tests for each layer.

## Example service

```java
package com.acme.app.service;

import org.springframework.stereotype.Service;

/** Builds greeting messages. */
@Service
public class GreetingService {

    /**
     * Greets the given name.
     *
     * @param name who to greet
     * @return the greeting
     */
    public String greet(String name) {
        return "Hello, " + name + "!";
    }
}
```
