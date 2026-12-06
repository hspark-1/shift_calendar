import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// secrets.properties 파일에서 환경변수 로드
val secretsFile = rootProject.file("secrets.properties")
val secretsProperties = Properties()
if (secretsFile.exists()) {
    secretsProperties.load(secretsFile.inputStream())
}

val kakao_stage_native_app_key = secretsProperties.getProperty("KAKAO_NATIVE_APP_KEY_STAGE")
    ?: project.findProperty("KAKAO_NATIVE_APP_KEY_STAGE")?.toString()
    ?: ""
val kakao_release_native_app_key = secretsProperties.getProperty("KAKAO_NATIVE_APP_KEY")
    ?: project.findProperty("KAKAO_NATIVE_APP_KEY")?.toString()
    ?: ""

android {
    namespace = "com.hspark.shiftmate"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.hspark.shiftmate"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        
        // Profile/Release 기본값. Flutter --dart-define과는 별도로 주입한다.
        manifestPlaceholders["KAKAO_NATIVE_APP_KEY"] = kakao_release_native_app_key

        // 네이버 네이티브 SDK 설정
        val naverClientId = secretsProperties.getProperty("NAVER_CLIENT_ID")
            ?: project.findProperty("NAVER_CLIENT_ID")?.toString()
            ?: ""
        val naverClientSecret = secretsProperties.getProperty("NAVER_CLIENT_SECRET")
            ?: project.findProperty("NAVER_CLIENT_SECRET")?.toString()
            ?: ""
        resValue("string", "naver_client_id", naverClientId)
        resValue("string", "naver_client_secret", naverClientSecret)
    }

    flavorDimensions += "distribution"
    productFlavors {
        create("store") {
            dimension = "distribution"
        }
        create("direct") {
            dimension = "distribution"
        }
    }

    buildTypes {
        debug {
            // Debug는 Stage Kakao 앱의 callback URL Scheme을 사용한다.
            manifestPlaceholders["KAKAO_NATIVE_APP_KEY"] = kakao_stage_native_app_key
        }
        release {
            manifestPlaceholders["KAKAO_NATIVE_APP_KEY"] = kakao_release_native_app_key
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

// flutter run에는 --build-number 옵션이 없다. 명시한 Debug 실행에만
// 실제 기기와 동일한 versionCode를 적용하여 다운그레이드를 방지한다.
val debug_build_number = providers.gradleProperty("SHIFTMATE_DEBUG_BUILD_NUMBER")
androidComponents {
    onVariants(selector().withBuildType("debug")) { variant ->
        debug_build_number.orNull?.let { raw_value ->
            val version_code = requireNotNull(raw_value.toIntOrNull()) {
                "SHIFTMATE_DEBUG_BUILD_NUMBER must be a positive integer."
            }
            require(version_code > 0) {
                "SHIFTMATE_DEBUG_BUILD_NUMBER must be a positive integer."
            }
            variant.outputs.forEach { output ->
                output.versionCode.set(version_code)
            }
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // AGP와 같은 버전의 Android APK 서명 검증기. 직접 배포 변형에만 포함.
    add("directImplementation", "com.android.tools.build:apksig:8.11.1")
}
