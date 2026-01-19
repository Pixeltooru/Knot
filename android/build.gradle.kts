buildscript {
    val kotlinVersion = "2.1.0"
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:8.9.1")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
        classpath("com.google.gms:google-services:4.4.2")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
        // Исключаем jcenter, так как он больше недоступен
        // jcenter()
    }
    
    // Принудительное разрешение зависимостей для совместимости со старыми плагинами
    configurations.all {
        resolutionStrategy {
            force("org.jetbrains.kotlin:kotlin-stdlib-jdk8:2.1.0")
            force("org.jetbrains.kotlin:kotlin-stdlib:2.1.0")
            force("org.jetbrains.kotlin:kotlin-stdlib-common:2.1.0")
            force("org.ow2.asm:asm:9.7")
            force("org.ow2.asm:asm-analysis:9.7")
            force("org.ow2.asm:asm-commons:9.7")
            force("org.ow2.asm:asm-util:9.7")
            force("net.sf.jopt-simple:jopt-simple:5.0.4")
            force("com.squareup:javapoet:1.13.0")
            force("com.google.protobuf:protobuf-java:3.25.5")
            force("com.google.protobuf:protobuf-java-util:3.25.5")
            force("com.google.crypto.tink:tink:1.15.0")
            force("com.google.flatbuffers:flatbuffers-java:24.3.25")
            force("org.tensorflow:tensorflow-lite-metadata:0.4.4")
            force("net.sf.proguard:proguard-gradle:7.6.0")
        }
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
    
    // ✅ КРИТИЧЕСКОЕ: Переопределяем Java версию для проблемных плагинов
    if (project.name in listOf("image_gallery_saver", "flutter_webrtc", "file_picker")) {
        afterEvaluate {
            if (project.hasProperty("android")) {
                val android = project.extensions.findByName("android") as? com.android.build.gradle.BaseExtension
                if (android != null) {
                    android.compileOptions.sourceCompatibility = JavaVersion.VERSION_17
                    android.compileOptions.targetCompatibility = JavaVersion.VERSION_17
                }
            }
        }
    }
    
    // Force all subprojects to use compileSdk 36 and JVM target 17
    afterEvaluate {
        if (project.hasProperty("android")) {
            val android = project.extensions.findByName("android")
            if (android != null) {
                try {
                    android::class.java.getMethod("setCompileSdkVersion", Int::class.java)
                        .invoke(android, 36)
                } catch (e: Exception) {
                    // Ignore if method doesn't exist
                }
            }
        }
        
        // ✅ FIX: Установить JVM target 17 для всех плагинов
            tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile> {
                kotlinOptions {
                    jvmTarget = "17"
                }
            }
    
            // ✅ FIX: Установить Java версию 17 для всех плагинов
            tasks.withType<JavaCompile> {
                sourceCompatibility = "17"
                targetCompatibility = "17"
            }
    
            // ✅ FIX: Добавить namespace для isar_flutter_libs плагина
            if (project.name == "isar_flutter_libs") {
                (project.extensions.findByName("android") as? com.android.build.gradle.LibraryExtension)?.apply {
                    namespace = "dev.isar.isar_flutter_libs"
                }
            }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
