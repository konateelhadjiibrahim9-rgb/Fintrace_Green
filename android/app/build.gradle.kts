import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "ci.fintrace.green"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    buildFeatures {
        buildConfig = true
    }

    // Configuration pour Google ML Kit
    defaultConfig {
        // Namespace pour les modules ML Kit
        buildConfigField("String", "MLKIT_NAMESPACE", "\"ci.fintrace.green\"")
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    // Override tflite_flutter Kotlin JVM target
    configurations.all {
        resolutionStrategy {
            force("org.jetbrains.kotlin:kotlin-stdlib:1.9.22")
        }
    }

    signingConfigs {
        create("release") {
            storeFile = file("C:/Users/EL_HADJI_IBRAHIM/Desktop/FINTRACE_GREEN/upload-keystore.jks")
            storePassword = "fintrace2026"
            keyAlias = "upload"
            keyPassword = "fintrace2026"
        }
    }

    defaultConfig {
        // Unique Application ID for FinTrace Green
        applicationId = "ci.fintrace.green"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = 35
        versionCode = 1
        versionName = "1.0.0"
        
        // Enable multidex to support apps with over 64K methods
        multiDexEnabled = true
    }

    buildTypes {
        release {
            // Temporarily using debug signing to bypass NullPointerException
            // TODO: Fix release signing configuration
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
    implementation("androidx.multidex:multidex:2.0.1")
    
    // Exclure firebase-iid pour éviter les conflits avec firebase-messaging
    configurations.all {
        resolutionStrategy {
            force("com.google.firebase:firebase-iid:21.1.0")
        }
    }
}

