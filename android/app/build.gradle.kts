import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Permanent release key: `android/key.properties` (gitignored, see
// `key.properties.example`) or the ANDROID_KEYSTORE_* environment used by CI
// and `scripts/build-release-apk.sh`. Without either, release builds keep the
// debug key so local runs and PR checks need no secrets.
val keyProperties =
    Properties().apply {
        rootProject.file("key.properties").takeIf { it.exists() }?.inputStream()?.use { load(it) }
    }

fun signingValue(property: String, environment: String): String? =
    listOf(System.getenv(environment), keyProperties.getProperty(property))
        .firstOrNull { !it.isNullOrBlank() }

val releaseStoreFile = signingValue("storeFile", "ANDROID_KEYSTORE_PATH")
val releaseStorePassword = signingValue("storePassword", "ANDROID_KEYSTORE_PASSWORD")
val hasReleaseKey = releaseStoreFile != null && releaseStorePassword != null

// A half-configured key must not silently fall back to the debug one.
require(hasReleaseKey || (releaseStoreFile == null && releaseStorePassword == null)) {
    "Release signing is incomplete: set both the keystore path and its password, or neither."
}

android {
    namespace = "io.github.dkutko.streetbridge"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "io.github.dkutko.streetbridge"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = rootProject.file(releaseStoreFile!!)
                storePassword = releaseStorePassword
                keyAlias = "street-bridge"
                // PKCS12 keystores use one password for the store and the key.
                keyPassword = releaseStorePassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
        }
    }

    packaging {
        // The APK is downloaded directly and carries three ABIs: compressed
        // native libraries roughly halve the download.
        jniLibs.useLegacyPackaging = true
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

// Apply Firebase Gradle plugins only when local google-services.json is present
// so CI builds without committed secrets continue to succeed.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}
