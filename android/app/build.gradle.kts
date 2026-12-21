import java.io.FileInputStream
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration

    id("com.google.gms.google-services")

    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Optional local release signing via git-ignored android/key.properties.
// Falls back to the debug key when android/key.properties is absent.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

gradle.taskGraph.whenReady {
    val releaseRequested = allTasks.any { it.project == project && it.name.contains("Release") }
    if (!releaseRequested || !hasReleaseKeystore) return@whenReady
    val missing =
        listOf("storePassword", "keyPassword", "keyAlias", "storeFile")
            .filter { keystoreProperties.getProperty(it).isNullOrBlank() }
    if (missing.isNotEmpty()) {
        throw GradleException(
            "android/key.properties is missing: ${missing.joinToString()}.",
        )
    }
    val storePath = keystoreProperties.getProperty("storeFile")
    if (!file(storePath).exists()) {
        throw GradleException(
            "android/key.properties: storeFile '$storePath' does not exist " +
                "(relative paths resolve against android/app/).",
        )
    }
}

android {
    // To rename the app: change BOTH `namespace` and `applicationId`, move
    // MainActivity.kt to the matching package folder, and update the iOS
    // PRODUCT_BUNDLE_IDENTIFIER in Xcode. Then re-run `flutterfire configure`.
    namespace = "com.aayushpandey.saddle"
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Unique Application ID (https://developer.android.com/studio/build/application-id.html).
        // Change it before your first Play Store upload — it can never change afterwards.
        applicationId = "com.aayushpandey.saddle"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (hasReleaseKeystore) {
                    signingConfigs.getByName("release")
                } else {
                    logger.warn(
                        "WARNING: android/key.properties not found — the release build is " +
                            "signed with the DEBUG key and cannot be published. " +
                            "See docs/CODE_SIGNING.md.",
                    )
                    signingConfigs.getByName("debug")
                }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    releaseRuntimeOnly("com.google.j2objc:j2objc-annotations:3.0.0")
}
