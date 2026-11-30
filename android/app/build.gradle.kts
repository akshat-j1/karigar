import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties().apply {
    if (keyPropertiesFile.exists()) {
        keyPropertiesFile.inputStream().use(::load)
    }
}

gradle.taskGraph.whenReady {
    val runsReleaseBuild = allTasks.any { task ->
        task.name.contains("Release", ignoreCase = true) &&
            (task.name.startsWith("assemble") ||
                task.name.startsWith("bundle") ||
                task.name.startsWith("package") ||
                task.name.startsWith("sign"))
    }
    if (runsReleaseBuild && !keyPropertiesFile.exists()) {
        throw GradleException(
            "Release builds require external signing in android/key.properties. " +
                "Debug signing is never substituted for release artifacts. See docs/SETUP.md (§7).",
        )
    }
}

android {
    namespace = "com.karigar.teammate"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Give the teammate build its own Android install and app data.
        applicationId = "com.karigar.teammate"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // record_android requires minSdk >= 24.
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keyPropertiesFile.exists()) {
            create("release") {
                val storePath = keyProperties.getProperty("storeFile")?.trim()
                val storePass = keyProperties.getProperty("storePassword")
                val alias = keyProperties.getProperty("keyAlias")?.trim()
                val keyPass = keyProperties.getProperty("keyPassword")
                if (storePath.isNullOrEmpty() || storePass.isNullOrEmpty() ||
                    alias.isNullOrEmpty() || keyPass.isNullOrEmpty()
                ) {
                    throw GradleException(
                        "android/key.properties must define non-empty storeFile, storePassword, keyAlias, and keyPassword.",
                    )
                }
                val resolvedKeystore = rootProject.file(storePath)
                if (!resolvedKeystore.exists()) {
                    throw GradleException(
                        "Configured release keystore file not found at: ${resolvedKeystore.absolutePath}",
                    )
                }
                storeFile = resolvedKeystore
                storePassword = storePass
                keyAlias = alias
                keyPassword = keyPass
            }
        }
    }

    buildTypes {
        release {
            // Debug keys are intentionally never used as a fallback for release builds.
            if (signingConfigs.findByName("release") != null) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
