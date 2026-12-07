pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    // Flutter/third-party plugins may add project repositories; prefer settings but allow them.
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        // Flutter engine artifacts (flutter_embedding_debug, arm64_v8a_debug, etc.)
        maven { url = uri("https://storage.googleapis.com/download.flutter.io") }

        // Repositori resmi sebagai cadangan
        google()
        mavenCentral()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.3.1" apply false
    id("org.jetbrains.kotlin.android") version "2.4.20" apply false
}

include(":app")

// app_links pins Android Gradle Plugin 9.2.1 in its own buildscript classpath.
// That pulls aaptcompiler-9.2.1, which timed out from dl.google.com and then
// made the Android plugin look missing. The app builds with 9.3.1.
gradle.beforeProject {
    buildscript.configurations.matching { it.name == "classpath" }.all {
        resolutionStrategy.eachDependency {
            if (requested.group == "com.android.tools.build" && requested.name == "gradle") {
                useVersion("9.3.1")
                because("Use the app Android Gradle Plugin instead of plugin-pinned AGP artifacts.")
            }
        }
    }
}
