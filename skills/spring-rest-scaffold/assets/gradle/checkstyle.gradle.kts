
// Checkstyle: the same checkstyle.xml (in the root) for the IDE and the build. Violations break the build.
checkstyle {
    toolVersion = "14.5.0"
    configFile = file("checkstyle.xml")
    maxWarnings = 0
}

// Like the Maven build: only the main sources are checked.
tasks.named<Checkstyle>("checkstyleTest") {
    enabled = false
}
