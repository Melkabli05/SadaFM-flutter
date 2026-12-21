import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val dartDefines = providers.gradleProperty("dart-defines").orElse("").get()
    .split(",").filter { it.isNotBlank() }
    .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8).split("=", limit = 2) }
    .filter { it.size == 2 }.associate { it[0] to it[1] }
val isDebugBuild = gradle.startParameter.taskNames.any {
    it.contains("debug", ignoreCase = true)
}
val offlinePreview = isDebugBuild && dartDefines["SADAFM_ANDROID_PREVIEW"] == "true"
val localDevelopment = isDebugBuild && dartDefines["LOCAL_DEVELOPMENT"] == "true"

android {
    namespace = "com.sadafm.mobile"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = if (offlinePreview) "com.sadafm.mobile.preview" else "com.sadafm.mobile"
        manifestPlaceholders["appLabel"] = if (offlinePreview) "SadaFM Preview" else "SadaFM"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = maxOf(26, flutter.minSdkVersion)
        manifestPlaceholders["auth0Domain"] = dartDefines["AUTH0_DOMAIN"] ?: "unconfigured.invalid"
        manifestPlaceholders["auth0Scheme"] = "com.sadafm.mobile"
        manifestPlaceholders["usesCleartextTraffic"] = localDevelopment.toString()
        // FirebaseInitProvider needs native resources when Android starts the
        // process to deliver a notification, before the Dart isolate exists.
        val firebaseResources = mapOf(
            "google_app_id" to dartDefines["FIREBASE_ANDROID_APP_ID"],
            "google_api_key" to dartDefines["FIREBASE_ANDROID_API_KEY"],
            "gcm_defaultSenderId" to dartDefines["FIREBASE_MESSAGING_SENDER_ID"],
            "project_id" to dartDefines["FIREBASE_PROJECT_ID"],
        )
        val firebaseSender = dartDefines["FIREBASE_MESSAGING_SENDER_ID"].orEmpty()
        if (firebaseResources.values.all { !it.isNullOrBlank() && !it.startsWith("YOUR_") } &&
            firebaseSender.matches(Regex("[0-9]+")) &&
            dartDefines["FIREBASE_ANDROID_APP_ID"].orEmpty().startsWith("1:$firebaseSender:android:")
        ) {
            firebaseResources.forEach { (name, value) ->
                resValue("string", name, requireNotNull(value))
            }
        }
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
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
