# Spring Security (OAuth2 resource server)

When to read this: the user chose `--security yes`.

`apply-assets.sh` already set the JWT `issuer-uri` and `audiences` in `application.properties`:

- with Keycloak, the local Keycloak from `compose.yaml`, with a realm in `keycloak/` (client
  `<artifactId>-client`, user `user` / `password`);
- without it, `${OAUTH2_ISSUER_URI}` from the environment, plus a placeholder issuer for the tests in
  `src/test/resources/config/application.properties`.

With OpenAPI it also wrote `OpenApiConfig` with the bearer scheme (the token field in Swagger UI and Scalar).
You write `SecurityConfig` and the tests below.

## Rules

- Stateless API with JWT bearer tokens only: no sessions, no form login, no HTTP Basic. CSRF protection is off
  because no cookie authenticates a request.
- Public: `/actuator/health`, and with OpenAPI also `/v3/api-docs/**` and the chosen pages: Swagger UI
  (`/swagger-ui.html`, `/swagger-ui/**`) and/or Scalar (`/scalar`, `/scalar/**`). The examples below show Swagger
  UI; `AGENTS.md` lists the pages of the project. Without OpenAPI leave those paths out of the rule. Everything
  else needs a token.
  `anyRequest().authenticated()` stays the last rule, so new endpoints are protected by default (OWASP API5).
- Authentication is not authorization. A use case that reads or changes an object checks that the caller may
  access it (OWASP API1). Pass `jwt.getSubject()` from the controller (`@AuthenticationPrincipal Jwt jwt`) to
  the use case when the example needs an owner. The example notes stay shared: no owner column.
- Never log tokens or put them in URLs.
- `SecurityConfig` goes in `infrastructure/config/` (clean) or `config/` (layered). With Modulith, put it in
  that package of the application's root package, not inside a feature module. Modulith sees that top-level
  package (`infrastructure` or `config`) as a module of its own; nothing depends on it, so
  `ModularityTests` still passes.

## SecurityConfig

```java
package com.acme.app.infrastructure.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;

/** Bearer-token security: public health and API docs, everything else needs a valid JWT. */
@Configuration
public class SecurityConfig {

    /**
     * Builds the security filter chain.
     *
     * @param http the security builder
     * @return the filter chain
     * @throws Exception if the chain cannot be built
     */
    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        return http
                .csrf(AbstractHttpConfigurer::disable)
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers("/actuator/health", "/swagger-ui.html", "/swagger-ui/**", "/v3/api-docs/**")
                        .permitAll()
                        .anyRequest().authenticated())
                .oauth2ResourceServer(oauth2 -> oauth2.jwt(Customizer.withDefaults()))
                .build();
    }
}
```

### With error handling (`--error-handling yes`, the default)

`ErrorHandlingConfig` (written by `apply-assets.sh`) has two beans that write 401 and 403 as ProblemDetail, like
every other error. Use them for a missing token (`exceptionHandling`) and for an invalid one
(`oauth2ResourceServer`, which has its own entry point):

```java
package com.acme.app.infrastructure.config;

import io.github.wimdeblauwe.errorhandlingspringbootstarter.ApiErrorResponseAccessDeniedHandler;
import io.github.wimdeblauwe.errorhandlingspringbootstarter.UnauthorizedEntryPoint;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;

/** Bearer-token security: public health and API docs, everything else needs a valid JWT. */
@Configuration
public class SecurityConfig {

    /**
     * Builds the security filter chain. 401 and 403 are ProblemDetail responses from {@link ErrorHandlingConfig}.
     *
     * @param http the security builder
     * @param unauthorizedEntryPoint writes 401 responses
     * @param accessDeniedHandler writes 403 responses
     * @return the filter chain
     * @throws Exception if the chain cannot be built
     */
    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http, UnauthorizedEntryPoint unauthorizedEntryPoint,
            ApiErrorResponseAccessDeniedHandler accessDeniedHandler) throws Exception {
        return http
                .csrf(AbstractHttpConfigurer::disable)
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers("/actuator/health", "/swagger-ui.html", "/swagger-ui/**", "/v3/api-docs/**")
                        .permitAll()
                        .anyRequest().authenticated())
                .oauth2ResourceServer(oauth2 -> oauth2
                        .jwt(Customizer.withDefaults())
                        .authenticationEntryPoint(unauthorizedEntryPoint)
                        .accessDeniedHandler(accessDeniedHandler))
                .exceptionHandling(exceptions -> exceptions
                        .authenticationEntryPoint(unauthorizedEntryPoint)
                        .accessDeniedHandler(accessDeniedHandler))
                .build();
    }
}
```

In `@WebMvcTest` tests import both: `@Import({SecurityConfig.class, ErrorHandlingConfig.class})`. Check the
`401` case for `application/problem+json` too.

## Tests

- `@WebMvcTest` does not pick up `@Configuration` classes: `@Import(SecurityConfig.class)` and mock the
  `JwtDecoder` (`@MockitoBean`), so no identity provider is contacted.
- Call with `jwt()` from `spring-security-test` for the normal cases, and add one call without a token that
  gets `401`.
- `POST` needs no CSRF token (CSRF is off), but it does need `jwt()`.
- Full-context tests (`@SpringBootTest`) start without an identity provider: the issuer is only contacted
  when a real token is checked.

```java
package com.acme.app.web.greeting;

import static org.mockito.BDDMockito.given;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.acme.app.application.greeting.GetGreeting;
import com.acme.app.infrastructure.config.SecurityConfig;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(GreetingController.class)
@Import(SecurityConfig.class)
class GreetingControllerTests {

    @Autowired
    private MockMvc mvc;

    @MockitoBean
    private JwtDecoder jwtDecoder;

    @MockitoBean
    private GetGreeting getGreeting;

    @Test
    void greetsAnAuthenticatedCaller() throws Exception {
        given(getGreeting.handle("World")).willReturn("Hello, World!");

        mvc.perform(get("/api/greetings").param("name", "World").with(jwt()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.message").value("Hello, World!"));
    }

    @Test
    void rejectsACallWithoutToken() throws Exception {
        mvc.perform(get("/api/greetings").param("name", "World"))
                .andExpect(status().isUnauthorized());
    }
}
```
