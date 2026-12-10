plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val buildRustArm64 by tasks.registering(Exec::class) {
    workingDir = file("../..")
    commandLine(
        "cargo",
        "build",
        "--manifest-path",
        "rust/Cargo.toml",
        "--lib",
        "--target",
        "aarch64-linux-android",
        "--release",
    )
}

val copyRustArm64So by tasks.registering(Copy::class) {
    dependsOn(buildRustArm64)
    from(file("../../rust/target/aarch64-linux-android/release/libdoomscroll_core.so"))
    into(file("src/main/jniLibs/arm64-v8a"))
}

tasks.named("preBuild").configure {
    dependsOn(copyRustArm64So)
}

android {
    namespace = "com.doomscroll.tracker"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    sourceSets {
        getByName("main") {
            kotlin.srcDir("../../bindings/kotlin")
        }
    }

    defaultConfig {
        applicationId = "com.doomscroll.tracker"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    testOptions {
        unitTests.all { test ->
            test.systemProperty("jna.library.path", file("../../rust/target/debug").absolutePath)
            test.doFirst {
                test.classpath = test.project.files(
                    test.classpath.files.sortedBy { f ->
                        if (f.name.startsWith("jna-") && f.name.endsWith(".jar") && !f.name.endsWith("-api.jar")) 0 else 1
                    },
                )
            }
        }
    }

    buildTypes {
        release {
            // Signing with the debug keys for now; release keystore is configured in Phase 6.
            signingConfig = signingConfigs.getByName("debug")
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("net.java.dev.jna:jna:5.14.0@aar")
    testImplementation("junit:junit:4.13.2")
    testImplementation("net.java.dev.jna:jna:5.14.0")
}
