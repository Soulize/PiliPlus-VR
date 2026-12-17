import com.android.build.gradle.internal.api.ApkVariantOutputImpl
import org.jetbrains.kotlin.konan.properties.Properties
import java.net.URI
import java.nio.file.Files
import java.nio.file.StandardCopyOption

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val agpMajorVersion = com.android.Version.ANDROID_GRADLE_PLUGIN_VERSION
    .substringBefore('.')
    .toInt()
val builtInKotlinProperty = providers.gradleProperty("android.builtInKotlin").orNull
val isBuiltInKotlinEnabled = agpMajorVersion >= 9 &&
        (builtInKotlinProperty == null || builtInKotlinProperty.toBoolean())
if (!isBuiltInKotlinEnabled) {
    apply(plugin = "org.jetbrains.kotlin.android")
}

android {
    namespace = "com.example.piliplus"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    sourceSets.getByName("main") {
        java.srcDir(rootProject.file("../../java"))
        assets.srcDir(layout.buildDirectory.dir("generated/vrAssets").get().asFile)
    }

    externalNativeBuild {
        cmake {
            path = rootProject.file("../../native/CMakeLists.txt")
            version = "3.22.1"
        }
    }
    androidResources {
        noCompress += "tflite"
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.piliplus"
        minSdk = maxOf(29, flutter.minSdkVersion)
        externalNativeBuild {
            cmake {
                arguments += "-DANDROID_STL=c++_shared"
            }
        }
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // The Flutter toolchain here emits libapp.so / libflutter.so exclusively for
        // arm64-v8a, while media_kit ships .so files for every ABI. Advertising
        // armeabi-v7a or x86_64 produces an APK that installs on those devices and then
        // dies immediately with "Couldn't find libflutter.so", and costs ~31 MB of dead
        // weight. Keep the declared native-code list in sync with what is really inside.
        ndk {
            abiFilters += listOf("arm64-v8a")
        }
    }

    // Belt and braces: the merge/strip tasks can stay cached against an older ABI filter
    // set, so drop the foreign architectures again at packaging time.
    packagingOptions.jniLibs.excludes += listOf(
        "lib/armeabi-v7a/**",
        "lib/armeabi/**",
        "lib/x86/**",
        "lib/x86_64/**",
    )

    packagingOptions.jniLibs.useLegacyPackaging = true

    val keyProperties = Properties().also {
        val properties = rootProject.file("key.properties")
        if (properties.exists())
            it.load(properties.inputStream())
    }

    val config = keyProperties.getProperty("storeFile")?.let {
        signingConfigs.create("release") {
            storeFile = file(it)
            storePassword = keyProperties.getProperty("storePassword")
            keyAlias = keyProperties.getProperty("keyAlias")
            keyPassword = keyProperties.getProperty("keyPassword")
            enableV1Signing = true
            enableV2Signing = true
        }
    }

    buildFeatures {
        prefab = true
        if (project.hasProperty("dev")) {
            resValues = true
        }
    }

    buildTypes {
        all {
            signingConfig = config ?: signingConfigs["debug"]
        }
        release {
            if (project.hasProperty("dev")) {
                applicationIdSuffix = ".dev"
                resValue(
                    type = "string",
                    name = "app_name",
                    value = "PiliPlus dev",
                )
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
        debug {
            applicationIdSuffix = ".debug"
        }
    }

    applicationVariants.all {
        val variant = this
        variant.outputs.forEach { output ->
            (output as ApkVariantOutputImpl).versionCodeOverride = flutter.versionCode
        }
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

dependencies {
    implementation("org.khronos.openxr:openxr_loader_for_android:1.1.65")
    implementation("org.tensorflow:tensorflow-lite:2.16.1")
    implementation("org.tensorflow:tensorflow-lite-gpu:2.16.1")
    implementation("org.tensorflow:tensorflow-lite-gpu-api:2.16.1")
}

val vrAssetDirectory = layout.buildDirectory.dir("generated/vrAssets")
val vrModelRevision = "c5f4d08ada037f067820322160ed6cac21f7974f"
val vrModelBase = "https://raw.githubusercontent.com/Gilleece/moonlight-android-xr/$vrModelRevision/app/src/main/assets"
val vrModels = mapOf(
    "zipdepth_512x288_fp16.tflite" to 12330168L,
    "zipdepth_256_int8dr.tflite" to 6302104L,
    "licenses/zipdepth_LICENSE.txt" to 1067L
)
val prepareVrModels = tasks.register("prepareVrModels") {
    inputs.property("revision", vrModelRevision)
    outputs.dir(vrAssetDirectory)
    doLast {
        val directory = vrAssetDirectory.get().asFile
        for ((name, size) in vrModels) {
            val target = directory.resolve(name)
            if (target.isFile && target.length() == size) continue
            target.parentFile.mkdirs()
            val temporary = target.resolveSibling(target.name + ".download")
            val connection = URI("$vrModelBase/$name").toURL().openConnection()
            connection.connectTimeout = 30000
            connection.readTimeout = 120000
            connection.getInputStream().use { input ->
                temporary.outputStream().use { output -> input.copyTo(output) }
            }
            check(temporary.length() == size) { "Incomplete VR asset: $name" }
            Files.move(temporary.toPath(), target.toPath(),
                StandardCopyOption.REPLACE_EXISTING)
        }
    }
}
tasks.named("preBuild").configure { dependsOn(prepareVrModels) }
