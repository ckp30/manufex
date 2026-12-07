// Repositories are managed in settings.gradle.kts via dependencyResolutionManagement.

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// Older Flutter plugins omit an Android namespace. AGP 8+ fails configuration
// without one, so fill it from the manifest package (or the Gradle group)
// before variants are created.
subprojects {
    val subproject = this
    pluginManager.withPlugin("com.android.library") {
        val androidExt = extensions.getByType(com.android.build.api.dsl.LibraryExtension::class.java)
        if (androidExt.namespace.isNullOrEmpty()) {
            val manifest = subproject.file("src/main/AndroidManifest.xml")
            val packageName = if (manifest.exists()) {
                Regex("""package\s*=\s*"([^"]+)"""")
                    .find(manifest.readText())
                    ?.groupValues
                    ?.getOrNull(1)
            } else {
                null
            }
            val groupName = subproject.group?.toString()
                ?.takeIf { it.isNotBlank() && it != "unspecified" }
            androidExt.namespace = packageName ?: groupName
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
