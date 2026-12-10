import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use(keystoreProperties::load)
}
val releaseRequested = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true)
}
val marketplaceLinkHost =
    providers.gradleProperty("MARKETPLACE_LINK_HOST")
        .orElse(System.getenv("MARKETPLACE_LINK_HOST") ?: "shopapp.example.com")
        .get()
val configuredApplicationId =
    providers.gradleProperty("ANDROID_APP_ID")
        .orElse(System.getenv("ANDROID_APP_ID") ?: "com.example.ecommerce_frontend")
        .get()
if (releaseRequested && !keystorePropertiesFile.exists()) {
    throw GradleException(
        "Release signing is not configured. Copy key.properties.example to " +
            "android/key.properties and provide the upload-keystore secrets.",
    )
}
if (releaseRequested) {
    val requiredSigningKeys =
        listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    val missingKeys = requiredSigningKeys.filter {
        keystoreProperties.getProperty(it).isNullOrBlank()
    }
    if (missingKeys.isNotEmpty()) {
        throw GradleException(
            "Missing release signing properties: ${missingKeys.joinToString()}",
        )
    }
    if (marketplaceLinkHost.endsWith("example.com") ||
        configuredApplicationId.startsWith("com.example.")) {
        throw GradleException(
            "Release App Links are not configured. Set MARKETPLACE_LINK_HOST " +
                "and ANDROID_APP_ID to production values.",
        )
    }
}

android {
    // The namespace is the Kotlin/R package of MainActivity, so it stays fixed
    // while applicationId follows ANDROID_APP_ID. flutter_tools also reads this
    // literal to find the app before the first APK exists (clean CI checkouts).
    namespace = "com.example.ecommerce_frontend"
    // permission_handler 13 compiles against API 37, above Flutter 3.50's
    // default; targetSdk (runtime behaviour) still follows Flutter.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    // Flutter's default NDK, which plugins such as integration_test require;
    // it moves with Flutter upgrades instead of drifting behind them.
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = configuredApplicationId
        manifestPlaceholders["marketplaceLinkHost"] = marketplaceLinkHost
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Never fall back to the insecure debug certificate. A local or CI
            // release must provide android/key.properties.
            signingConfig = signingConfigs.findByName("release")
        }
    }
}

// AGP 9 owns Kotlin compilation; the JVM target lives in the kotlin extension.
kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
