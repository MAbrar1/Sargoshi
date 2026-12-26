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
    // Credential Manager for passkeys and cross-platform security keys (SG:ACC-07, SG:ACC-20).
    implementation("androidx.credentials:credentials:1.6.0")
    implementation("androidx.credentials:credentials-play-services-auth:1.6.0")
    // Google Code Scanner for Recovery Kit QR scanning without camera permission (SG:ACC-13).
    implementation("com.google.android.gms:play-services-code-scanner:16.1.0")
    // Play Install Referrer so invite links survive install (SG:GRW-03).
    implementation("com.android.installreferrer:installreferrer:2.2")
}
