/*
Tujuan: Konfigurasi Gradle module Android app Flutter ACCESS-ABILITY.
Caller: Flutter/Gradle build tasks seperti assembleDebug, flutter run, dan release build.
Dependensi: Android Gradle Plugin, Kotlin Gradle plugin, Flutter Gradle plugin, Google Services plugin, Firebase BOM, desugar_jdk_libs.
Main Functions: plugins, dependencies, android compile/default/build config, flutter source path.
Side Effects: Menentukan dependency native Android, Java/Kotlin target, desugaring, applicationId, dan output build app.
*/

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}


dependencies {
  implementation(platform("com.google.firebase:firebase-bom:34.13.0"))
  implementation("com.google.firebase:firebase-analytics")
  coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

android {
    namespace = "com.example.access_ability"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.access_ability"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
