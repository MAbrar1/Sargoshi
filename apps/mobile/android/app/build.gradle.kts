// @summary Android application module for app.sargoshi (SDK 36, minSdk 26, JDK 17).
plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "app.sargoshi"
    compileSdk = 36
    ndkVersion = "27.3.13750724"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.sargoshi"
        minSdk = 26
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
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

val repoRoot = rootProject.projectDir.resolve("../../..")

val buildRustFfi by tasks.registering(Exec::class) {
    workingDir(repoRoot)
    commandLine("node", "tools/build-ffi.mjs", "--android")
}

tasks.named("preBuild") {
    dependsOn(buildRustFfi)
}

dependencies {
    // Android SMS Retriever API for one-time-code auto-fill without SMS permission (SG:ACC-01).
    implementation("com.google.android.gms:play-services-auth-api-phone:18.3.1")
}
