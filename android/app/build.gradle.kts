import java.util.Properties
import java.io.FileInputStream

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

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

val requiredReleaseSigningProperties = listOf(
    "keyAlias",
    "keyPassword",
    "storeFile",
    "storePassword",
)
val hasReleaseSigning = requiredReleaseSigningProperties.all { property ->
    !keystoreProperties.getProperty(property).isNullOrBlank()
}
val requireReleaseSigning = System.getenv("FINTRACE_REQUIRE_RELEASE_SIGNING")
    ?.equals("true", ignoreCase = true) == true
// CI creates the production AAB unsigned and signs it in a separate, standard
// jarsigner step. This avoids relying on AGP's bundle signing task while still
// requiring the same release-signing material in CI.
val buildUnsignedBundle = System.getenv("FINTRACE_UNSIGNED_AAB")
    ?.equals("true", ignoreCase = true) == true

if (requireReleaseSigning && !hasReleaseSigning) {
    throw GradleException(
        "Release signing is required, but android/key.properties is incomplete. " +
            "Provide the CI signing secrets without committing them."
    )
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

    signingConfigs {
        create("release") {
            if (hasReleaseSigning) {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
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

    flavorDimensions += "environment"
    productFlavors {
        create("production") {
            dimension = "environment"
        }
        create("staging") {
            dimension = "environment"
        }
    }

    buildTypes {
        release {
            // Les clés de publication sont injectées par android/key.properties,
            // ignoré par Git et fourni uniquement par la CI ou le poste de release.
            // Sans ces propriétés, le build local est uniquement une validation
            // technique et utilise la clé debug; il ne peut pas être publié.
            signingConfig = if (buildUnsignedBundle) {
                null
            } else if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

// Production uses the committed production google-services.json. Staging
// receives FirebaseOptions from StagingFirebaseOptions at runtime, with its
// public Web API key injected through --dart-define. Do not let the Google
// Services plugin silently reuse the production JSON for a staging variant.
tasks.configureEach {
    if (name.startsWith("processStaging") && name.endsWith("GoogleServices")) {
        enabled = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget = JvmTarget.fromTarget("17")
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

