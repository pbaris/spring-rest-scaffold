# Spring Security (OAuth2 resource server)

When to read this: the user chose `--security yes`.

`apply-assets.sh` already set the JWT `issuer-uri` and `audiences` in `application.properties`, and added
Keycloak to `compose.yaml` with a realm in `keycloak/` (client `<artifactId>-client`, user `user` /
`password`). You write `SecurityConfig`, the OpenAPI security scheme and the tests below.

## Rules

- Stateless API with JWT bearer tokens only: no sessions, no form login, no HTTP Basic. CSRF protection is off
  because no cookie authenticates a request.
- Public: `/actuator/health`, Swagger UI (`/swagger-ui.html`, `/swagger-ui/**`) and `/v3/api-docs/**`.
  Everything else needs a token. `anyRequest().authenticated()` stays the last rule, so new endpoints are
  protected by default (OWASP API5).
- Authentication is not authorization. A use case that reads or changes an object checks that the caller may
  access it (OWASP API1). Pass `jwt.getSubject()` from the controller (`@AuthenticationPrincipal Jwt jwt`) to
  the use case when the example needs an owner. The example notes stay shared: no owner column.
- Never log tokens or put them in URLs.
- `SecurityConfig` goes in `infrastructure/config/` (clean) or `config/` (layered). With Modulith, put it in
  that package of the application's root package, outside every module.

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

## OpenAPI: the Authorize button in Swagger UI

```java
package com.acme.app.infrastructure.config;

import io.swagger.v3.oas.annotations.OpenAPIDefinition;
import io.swagger.v3.oas.annotations.enums.SecuritySchemeType;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.security.SecurityScheme;
import org.springframework.context.annotation.Configuration;

/** Tells Swagger UI that the API takes a JWT bearer token. */
@Configuration
@OpenAPIDefinition(security = @SecurityRequirement(name = "bearer"))
@SecurityScheme(name = "bearer", type = SecuritySchemeType.HTTP, scheme = "bearer", bearerFormat = "JWT")
public class OpenApiConfig {
}
```

## Tests

- `@WebMvcTest` does not pick up `@Configuration` classes: `@Import(SecurityConfig.class)` and mock the
  `JwtDecoder` (`@MockitoBean`), so no identity provider is contacted.
- Call with `jwt()` from `spring-security-test` for the normal cases, and add one call without a token that
  gets `401`.
- `POST` needs no CSRF token (CSRF is off), but it does need `jwt()`.
- Full-context tests (`@SpringBootTest`) start without Keycloak: the issuer is only contacted when a real token
  is checked.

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
