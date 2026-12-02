# OpenWiki instructions

## Audience

Developers and coding agents working on this project. They know Java and Spring Boot.

## Scope

- Document: architecture, modules/features, REST endpoints, data model, configuration, how to build, run and test.
- Skip: generated code, build output, IDE files, the Maven wrapper.
- `AGENTS.md` holds the project rules. Link to it, do not repeat it.

## Writing style

Write very short and plain. Every word must earn its place.

- Short declarative sentences. Subject, verb, object.
- No intros, no summaries of what comes next, no closing remarks.
- No filler words: "basically", "simply", "in order to", "it is important to note".
- Lists and tables before prose.
- Keep code names, commands, paths and technical terms exactly as in the code.
- One topic per page. Link instead of repeating.
- Examples beat explanations.

Example:

- Wrong: "In order to create a new note, the client should basically send a POST request to the notes endpoint."
- Right: "Create note: `POST /api/notes`."
