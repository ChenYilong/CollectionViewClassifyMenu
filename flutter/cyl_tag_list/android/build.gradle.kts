group = "com.cyl.cyl_tag_list"
version = "1.0-SNAPSHOT"

buildscript {
    val kotlinVersion = "2.4.0"
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:9.1.1")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
        // The Kotlin CYLTagListView (android/merged/library), published by
        // android/scripts/gradle.sh merged :library:publishReleasePublicationToBuildRepository (see README.md).
        maven { url = uri(providers.gradleProperty("cyl.classifymenu.repo").getOrElse("${projectDir}/../../../android/merged/library/build/repo")) }
    }
}

// classifymenu needs CYLTabBarController's utils module, which needs
// com.github.ChenYilong.CYLDeallocBlockExecutor:cyl-dealloc-block-executor-core:1.4.0, only on JitPack. The app module resolves
// it (its runtime classpath), so the repository goes to every project of the app's build: `allprojects` above, in a plugin's
// build file, reaches only this plugin. Limited to com.github.ChenYilong and its subgroups: JitPack names a module of a
// multi-module repository com.github.ChenYilong.<repository>, and includeGroup matches a group exactly.
rootProject.allprojects {
    repositories {
        maven("https://jitpack.io") { content { includeGroupByRegex("com\\.github\\.ChenYilong(\\..+)?") } }
    }
}

plugins {
    id("com.android.library")
}

android {
    namespace = "com.cyl.cyl_tag_list"

    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
        getByName("test") {
            java.srcDirs("src/test/kotlin")
        }
    }

    defaultConfig {
        minSdk = 24
    }

    testOptions {
        unitTests {
            isIncludeAndroidResources = true
            all {
                it.useJUnitPlatform()

                it.outputs.upToDateWhen { false }

                it.testLogging {
                    events("passed", "skipped", "failed", "standardOut", "standardError")
                    showStandardStreams = true
                }
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("io.github.chenyilong:cyl-collection-view-classify-menu:0.1.0")
}
