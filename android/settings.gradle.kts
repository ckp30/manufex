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

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.1.0" apply false
    id("org.jetbrains.kotlin.android") version "2.4.0" apply false
}

include(":app")

// app_links pins Android Gradle Plugin 9.2.1 in its own buildscript classpath.
// That pulls aaptcompiler-9.2.1, which timed out from dl.google.com and then
// made the Android plugin look missing. The app already builds with 9.1.0.
gradle.beforeProject {
    buildscript.configurations.matching { it.name == "classpath" }.all {
        resolutionStrategy.eachDependency {
            if (requested.group == "com.android.tools.build" && requested.name == "gradle") {
                useVersion("9.1.0")
                because("Use the app Android Gradle Plugin instead of a plugin-pinned 9.2.1 download.")
            }
        }
    }
}
