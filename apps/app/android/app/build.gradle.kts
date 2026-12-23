// Add: `dart-define`でファイルを読み込みのため
import java.util.Base64

// Add: `*.properties`ファイルの読み込みのため
import java.io.FileInputStream
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")

    // Add: Firebase
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

// Add: dart-defines
val dartDefines = if (project.hasProperty("dart-defines")) {
    project.property("dart-defines")
        .toString()
        .split(",")
        .associate { entry ->
            val pair = String(Base64.getDecoder().decode(entry), Charsets.UTF_8).split("=")
            // valueがemptyの時にlastがkeyになるので、lengthが2でなければ空のmapにする
            if (pair.size == 2) pair[0] to pair[1] else "" to ""
        }
        .filterKeys { it.isNotEmpty() }
} else {
    emptyMap<String, String>()
}

// Add: android/key.propertiesの読み込み
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// Add: 
val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    localProperties.load(FileInputStream(localPropertiesFile))
}

// Add: アイコンや`google-services.json`の環境毎の読み替え
// Firebase Crashlyticsも対応されたら削除すること
val copySources by tasks.registering(Copy::class) {
    copy {
        from("src/${dartDefines["flavor"]}/res")
        into("src/main/res")
    }
    copy {
        from("src/main/res/google-services.json")
        into("./.")
    }
}

tasks.named("preBuild") {
    dependsOn(copySources)
}


android {
    namespace = "com.yakuran.family_wish_list"
    // permission_handler 13 requires Android API 37.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17

        // Add: local_notifications
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = dartDefines["androidPackageName"]
        testInstrumentationRunner = "pl.leancode.patrol.PatrolJUnitRunner"
        testInstrumentationRunnerArguments["clearPackageData"] = "true"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 35
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        resValue("string", "app_name", dartDefines["appName"] ?: "")
        resValue("string", "deeplink_scheme", dartDefines["deeplinkScheme"] ?: "")
        resValue("bool", "branch_test_mode", dartDefines["branchTestMode"] ?: "false")
    }
    
    // Add: 
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String
        }
    }
    buildTypes {
        release {
            // Signing with the debug keys for now,
            // so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            signingConfig = signingConfigs.getByName("release")
        }
    }

    testOptions {
        execution = "ANDROIDX_TEST_ORCHESTRATOR"
        // Robolectric がマニフェストとリソースを読む
        unitTests.isIncludeAndroidResources = true
    }
}

// 課金SDKに含まれる Amazon の受信クラスは JVM の検証を通らない形式で、
// Robolectric がマニフェストから生成する時に VerifyError になるため、
// unit test の JVM だけで検証を省く。アプリのビルドには影響しない。
tasks.withType<Test>().configureEach {
    jvmArgs("-noverify")
    testLogging {
        exceptionFormat = org.gradle.api.tasks.testing.logging.TestExceptionFormat.FULL
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

dependencies {
    androidTestUtil("androidx.test:orchestrator:1.5.1")
    testImplementation("junit:junit:4.13.2")
    testImplementation("androidx.test:core:1.6.1")
    testImplementation("org.robolectric:robolectric:4.16.1")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// 単体テストの資産をまとめる前に、Flutterの資産のコピーを終わらせる
// (Flutterのプラグインが依存を宣言していないため、Gradleの検証で失敗する)
tasks.matching { it.name == "packageDebugUnitTestForUnitTest" }.configureEach {
    dependsOn("copyFlutterAssetsDebug")
}

flutter {
    source = "../.."
}
