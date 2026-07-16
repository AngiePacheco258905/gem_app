plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    //id("kotlin-android") // Potrebbe essere rimosso se "org.jetbrains.kotlin.android" è sufficiente
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("org.jetbrains.kotlin.android") // Plugin Kotlin per Android
    id("com.google.secrets_gradle_plugin") // Plugin per gestire le chiavi API in modo sicuro
}

android {
    namespace = "com.example.gem_app_new"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.gem_app_new"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        minSdk = 23 // Assicurati che questo sia corretto e non in conflitto con flutter.minSdkVersion
    }

    // QUESTO È IL BLOCCO CHIAVE: buildTypes DEVE CONTENERE release E debug DIRETTAMENTE AL SUO INTERNO
    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug") // Configurazione della firma per la build di rilascio

            secrets { // Blocco secrets per la build di rilascio
                propertiesFileName = "secrets.properties"
                defaultPropertiesFileName = "local.defaults.properties"
            }
        }
        // IL BLOCCO DEBUG VA QUI, ALLO STESSO LIVELLO DI RELEASE
        debug { // Blocco per la configurazione della build di debug
            // Aggiungi qui le configurazioni specifiche per il debug
            secrets { // Blocco secrets per la build di debug
                propertiesFileName = "secrets.properties" // Usa il tuo file secrets effettivo
                defaultPropertiesFileName = "local.defaults.properties" // Usa il tuo file delle proprietà predefinite
            }
        }
    }

    flutter {
        source = "../.."
    }
}

dependencies {
    // Import the Firebase BoM
    implementation(platform("com.google.firebase:firebase-bom:33.14.0"))

    // TODO: Add the dependencies for Firebase products you want to use
    // When using the BoM, don't specify versions in Firebase dependencies
    implementation("com.google.firebase:firebase-analytics")
    implementation("com.google.firebase:firebase-storage")


    // Add the dependencies for any other desired Firebase products
    // https://firebase.google.com/docs/android/setup#available-libraries
}
