import java.util.Properties

// The upload key, kept out of the repository.
//
// `android/key.properties` and `android/keystore/` are both git-ignored: a
// signing key in version control is a signing key anyone who clones the
// repository can publish with. Losing this key means never being able to update
// the Play listing again — back it up somewhere that is not this machine.
//
// Absent on a machine that has not been given the key, in which case release
// builds fall back to the debug signing config below and simply cannot be
// uploaded, which is the correct failure.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) {
        file.inputStream().use { load(it) }
    }
}
val hasUploadKey = keystoreProperties.containsKey("storeFile")

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.tejavarshith.consoup"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.tejavarshith.consoup"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasUploadKey) {
            create("upload") {
                storeFile = rootProject.file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Play rejects anything signed with the debug key outright, so a
            // release build without the upload key is not worth producing —
            // but falling back keeps `flutter run --release` working on a
            // machine that does not have it.
            signingConfig = if (hasUploadKey) {
                signingConfigs.getByName("upload")
            } else {
                signingConfigs.getByName("debug")
            }

            // Code shrinking is off. It builds and it does cut the download,
            // but it also means every reflective lookup — Firestore's
            // serialisation, Google Sign-In, the Flutter engine's Play Core
            // references — needs a keep rule that is only discovered when
            // something breaks in release and not in debug. Not a trade worth
            // making on the build going to the first testers. Turn it on later
            // with a real device to test against.
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}
