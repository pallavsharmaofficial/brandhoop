import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

// Release signing comes from keystore.properties (never committed). See README.md.
val keystoreProps = Properties().apply {
    val f = rootProject.file("keystore.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "in.hooplock.agent"
    compileSdk = 36

    defaultConfig {
        applicationId = "in.hooplock.agent"
        minSdk = 26
        targetSdk = 35
        versionCode = 10
        versionName = "1.0.9"
        // ./gradlew assembleRelease -PhoopTest  -> test build that keeps adb (never sell one)
        // Where setup diagnostics go before the QR's server address is known: -PdiagUrl=https://...
        buildConfigField("String", "DIAG_URL", "\"" + (project.findProperty("diagUrl") ?: "") + "\"")
        buildConfigField("boolean", "ALLOW_ADB", if (project.hasProperty("hoopTest")) "true" else "false")
    }

    signingConfigs {
        if (keystoreProps.isNotEmpty()) {
            create("release") {
                storeFile = rootProject.file(keystoreProps.getProperty("storeFile"))
                storePassword = keystoreProps.getProperty("storePassword")
                keyAlias = keystoreProps.getProperty("keyAlias")
                keyPassword = keystoreProps.getProperty("keyPassword")
                // v1 (JAR) + v2. With minSdk 26 AGP signs v2 only; the setup wizard's QR install check
                // is more reliable with a v1 signature present. Same certificate, so the QR checksum is unchanged.
                enableV1Signing = true
                enableV2Signing = true
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            if (keystoreProps.isNotEmpty()) signingConfig = signingConfigs.getByName("release")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
    buildFeatures { buildConfig = true }
    lint { abortOnError = false }
}

dependencies {
    implementation("androidx.core:core-ktx:1.16.0")
    implementation("androidx.work:work-runtime-ktx:2.10.5")
    implementation("com.google.firebase:firebase-messaging:24.1.2")
    implementation("com.google.zxing:core:3.5.3")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}
