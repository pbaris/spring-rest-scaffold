# Spring Modulith

When to read this: the user chose `--modulith yes`.

## Layout

Each direct sub-package of the main package is an application module:

```
com.acme.app
├── AppApplication.java
├── greeting/                 module "greeting"
│   ├── GreetingApi.java      public API of the module (types in the module root are visible to other modules)
│   └── (architecture layout inside, e.g. domain/, application/, infrastructure/, web/)
└── note/                     module "note"
```

- Sub-packages of a module are **internal**: other modules must not use them.
- Apply the chosen architecture (clean or layered) **inside each module**, not at the top level.
- Modules communicate through the module's root-package API or, better, through application events
  (`ApplicationEventPublisher` + `@ApplicationModuleListener`).
- Shared code that really belongs to everyone goes in a module named `shared` with only root-package types.

For the example, generate one module: `greeting` without a database, `note` with one.

With a database, Modulith stores published events in the `event_publication` table. The script already added
its Liquibase changeset (`changes/000-modulith-event-publication.yaml`); do not remove it.

## Verifying the boundaries

Add this test. It fails when a module uses another module's internals or when modules form a cycle.

```java
package com.acme.app;

import org.junit.jupiter.api.Test;
import org.springframework.modulith.core.ApplicationModules;

class ModularityTests {

    @Test
    void verifiesModularStructure() {
        ApplicationModules.of(AppApplication.class).verify();
    }
}
```

Replace `AppApplication` with the real application class. Test classes are package-private, so they need no
Javadoc.
