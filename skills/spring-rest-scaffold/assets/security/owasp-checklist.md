# OWASP security review checklist

Use this list for **every** code review of this project: a pull request, a diff or the whole code base.
It covers the [OWASP Top 10:2025](https://top10.owasp.org/2025/) and the
[OWASP API Security Top 10:2023](https://api-security.owasp.org/editions/2023/en/0x11-t10/).

## How to review

1. Go through **all 20 items**, in order. Do not skip one because the change looks unrelated.
2. For each item write one of:
   - **Finding**: file and line, what is wrong, how it can be exploited, the fix. Severity: high, medium or low.
   - **OK**: what you checked.
   - **Not applicable**: why (e.g. "no outbound HTTP calls in the code base").
3. Findings come first in the report, highest severity first.
4. A high finding blocks the merge until it is fixed.

## OWASP Top 10:2025

### A01:2025 - Broken Access Control

- Every endpoint that reads or changes data checks that the caller may do it, on the server.
- Ids in the path or body (`/api/notes/{id}`) are checked against the caller's ownership (see API1).
- CORS allows only known origins; no `allowedOrigins("*")` together with credentials.
- No access decisions based on headers, hidden fields or parameters the client controls.

### A02:2025 - Security Misconfiguration

- Actuator exposes only what is needed (`health`, maybe `info`); no `env`, `heapdump`, `beans` or `*` in production.
- Swagger UI, Scalar and `/v3/api-docs` are disabled or protected in production profiles.
- No stack traces or exception messages in responses (`server.error.include-stacktrace=never`,
  ProblemDetail without internals).
- No default or test credentials, no `spring.h2.console.enabled=true` outside local development.

### A03:2025 - Software Supply Chain Failures

- New dependencies are needed, maintained and come from Maven Central; versions are managed by the Spring Boot
  parent where possible.
- No milestone, snapshot or abandoned library without a reason written in the pull request.
- Known vulnerabilities in dependencies are checked (e.g. GitHub Dependabot or OWASP Dependency-Check).
- The Maven or Gradle wrapper and the build plugins come from trusted sources; no downloads of scripts or jars in the build.

### A04:2025 - Cryptographic Failures

- Secrets (passwords, keys, tokens) are not in the code, in `application.properties` or in Git; they come from
  the environment or a secret store.
- Passwords are hashed with a password encoder (BCrypt, Argon2), never stored plain or with a fast hash.
- Sensitive data travels over TLS; no `http://` URLs for external systems.
- Random values for security (tokens, ids) use `SecureRandom` or `UUID.randomUUID()`, never `Random`.

### A05:2025 - Injection

- SQL goes through Spring Data, JPA parameters or `JdbcTemplate` parameters; never string concatenation into
  SQL, JPQL or native queries.
- No user input in shell commands, file paths, LDAP or SpEL expressions.
- Request bodies and parameters are validated with Bean Validation (`@Valid`, `@NotBlank`, `@Size`, `@Pattern`).
- Output that may end up in HTML or logs is encoded or sanitised (log injection: no raw CR/LF from input).

### A06:2025 - Insecure Design

- Business rules (limits, states, ownership) are enforced in the domain or application layer, not only in the
  client.
- Every new feature has an answer to "what can a malicious caller do with this?"
- Flows that can be abused (sign-up, password reset, payments) have limits (see API6).
- Tests cover the "must not be allowed" cases, not only the happy path.

### A07:2025 - Authentication Failures

- Endpoints that need a caller identity are authenticated; anonymous access is a deliberate decision.
- Tokens (JWT, sessions) are validated: signature, expiry, issuer, audience.
- Login and token endpoints are rate limited; failed attempts do not reveal whether the user exists.
- No credentials or tokens in URLs or logs.

### A08:2025 - Software or Data Integrity Failures

- No Java deserialisation of untrusted data; Jackson polymorphic typing (`@JsonTypeInfo` with class names,
  default typing) is not enabled for input.
- Data from other systems or files is validated before it is trusted.
- Liquibase changesets that already ran are never changed; schema changes are reviewed like code.
- Webhooks or callbacks check a signature.

### A09:2025 - Security Logging and Alerting Failures

- Security events are logged: failed logins, access denied, validation failures on sensitive endpoints.
- Logs never contain passwords, tokens, full card numbers or other personal data that is not needed.
- Log entries have enough context (who, what, when) to investigate, without the sensitive values.
- Errors that matter for security are not swallowed silently.

### A10:2025 - Mishandling of Exceptional Conditions

- Exceptions are handled centrally and returned as ProblemDetail; no `catch (Exception e) {}` that hides errors.
- A failure leaves no half-done state: transactions (`@Transactional`) wrap multi-step changes.
- Failures "fail closed": an error in a security check denies access, it does not allow it.
- Timeouts and resource errors (database, external calls) are handled, with limits on retries.

## OWASP API Security Top 10:2023

### API1:2023 - Broken Object Level Authorization

- Every endpoint that takes an object id checks that the caller may access **that** object, not only that the
  caller is logged in.
- Repository queries are scoped to the caller where it applies (e.g. `findByIdAndOwnerId`).
- Ids are not guessable where it matters (UUIDs instead of sequences), but this is never the only protection.

### API2:2023 - Broken Authentication

- Authentication is done by Spring Security, not by hand-written filters or header checks.
- Token endpoints and password changes need the current credentials and are rate limited.
- Tokens have a short lifetime; refresh and revocation are handled.

### API3:2023 - Broken Object Property Level Authorization

- Requests bind to dedicated request records, never directly to entities (no mass assignment of `id`, `owner`,
  `role`, `status`).
- Responses use dedicated response records that expose only the fields the caller may see; entities are never
  returned from controllers.
- Fields that only some roles may change are checked in the use case.

### API4:2023 - Unrestricted Resource Consumption

- List endpoints are paginated with a maximum page size; no unbounded `findAll()` over the API.
- Request sizes are limited: `@Size` on strings and collections, a maximum upload size
  (`spring.servlet.multipart.max-file-size`).
- Expensive endpoints are rate limited; external calls and queries have timeouts.

### API5:2023 - Broken Function Level Authorization

- Admin or internal endpoints are protected by role, not hidden behind an unusual path.
- Every HTTP method on a path is checked (a `GET` may be public while `DELETE` must not be).
- Authorization rules are in one place (security configuration or method security), and new endpoints are
  denied by default.

### API6:2023 - Unrestricted Access to Sensitive Business Flows

- Flows that can be automated for profit or abuse (sign-up, buying, booking, voting, sending messages) have
  limits per user or device.
- The review names the business flows of the change and how they are protected.

### API7:2023 - Server Side Request Forgery

- No HTTP call to a URL taken from user input. If it is needed, the host is checked against an allow list.
- Redirects are not followed blindly; internal addresses (localhost, 169.254.169.254, private ranges) are
  blocked.

### API8:2023 - Security Misconfiguration

- Security headers are set by Spring Security defaults and not turned off without a reason.
- Only the HTTP methods that are needed are allowed; `OPTIONS`/CORS settings are explicit.
- Profiles for local development (H2 console, debug logging, open API documentation pages) are not active in production.

### API9:2023 - Improper Inventory Management

- Every endpoint is documented in the OpenAPI description (springdoc) and in the README's API section.
- Old API versions and test or debug endpoints are removed, not left reachable.
- Each environment (dev, test, prod) is known, with its own configuration and data.

### API10:2023 - Unsafe Consumption of APIs

- Responses from external APIs are validated like user input before they are used or stored.
- External calls use TLS, timeouts and limits on response size.
- Redirects and errors from external APIs are handled; their messages are not passed through to callers.
