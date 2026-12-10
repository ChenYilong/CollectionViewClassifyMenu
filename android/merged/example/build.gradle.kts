// The example: one CYLTabBarController (by commit, see ../settings.gradle.kts) with a tab per example.
plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
}

android {
    lint {
        // lifecycle's NonNullableMutableLiveDataDetector crashes this Android Gradle Plugin's lint
        // (IncompatibleClassChangeError in visitCallExpression), which failed every release build (lintVitalAnalyzeRelease).
        disable += "NullSafeMutableLiveData"
    }
    // The shared example database of every platform (Example-Shared/Database/cyl_places.sqlite, docs/cross-platform.md).
    sourceSets["main"].assets.srcDir("../../../Example-Shared/Database")
    // The iOS examples' bundles (strings, data, animations), each under its own folder: see copyExampleBundles.
    sourceSets["main"].assets.srcDir(layout.buildDirectory.dir("generated/cylBundles"))
    // The menu example's tab icons and Lottie images (its Assets.xcassets), as drawables: see copyExampleImages.
    sourceSets["main"].res.srcDir(layout.buildDirectory.dir("generated/cylRes"))
    namespace = "com.cyl.classifymenu.example"
    compileSdk = 35
    defaultConfig {
        applicationId = "com.cyl.classifymenu.example"
        minSdk = 23
        targetSdk = 35
        versionCode = 1
        versionName = "1.0"
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
    testOptions {
        unitTests.isIncludeAndroidResources = true
    }
}

dependencies {
    implementation(project(":library"))
    // CYLTabBarController for Android: the commit in gradle.properties, built from source by the included build.
    implementation("io.github.chenyilong:cyl-tab-bar-controller:0.0.0")
    implementation(libs.androidx.appcompat)
    implementation(libs.androidx.fragment.ktx)
    implementation(libs.androidx.recyclerview)
    implementation(libs.androidx.coordinatorlayout)
    implementation(libs.material)
    implementation(libs.glide)
    // Animated tag icons (the Styles and Animations screens of the menu example): CYLTabBarController's animation
    // engine registers Lottie, PAG, Rive and SVGA when their libraries are present (GIF needs none).
    implementation(libs.lottie)
    implementation(libs.libpag)
    implementation(libs.rive)
    implementation(libs.svgaplayer)
    testImplementation(libs.junit)
    testImplementation(libs.robolectric)
    testImplementation(libs.androidx.test.core)
    // The device tests (androidTest), as the library declares them.
    androidTestImplementation("androidx.test:runner:1.3.0")
    androidTestImplementation(libs.junit)
}

// The PAG files (pag-ios/*.pag) are gitignored: the iOS `pod install` downloads them with scripts/fetch-animation-resources.py, and without
// them the PAG tags of the animation screen draw their titles only (the engine swallows the missing file). Downloaded before the first
// build when Example-Shared/PAGResources/pag-ios/tab_home.pag is missing; python3, then `py -3` (on Windows python3 is often the Store stub),
// then python; a failure is reported as a warning and the build goes on (the PAG tags then show their titles).
val fetchPAGResources by tasks.registering {
    val repositoryRoot = rootProject.file("../..")
    val sample = File(repositoryRoot, "Example-Shared/PAGResources/pag-ios/tab_home.pag")
    onlyIf { !sample.exists() }
    doLast {
        val script = File(repositoryRoot, "scripts/fetch-animation-resources.py").absolutePath
        val interpreters = listOf(listOf("python3"), listOf("py", "-3"), listOf("python"))
        var fetched = false
        for (interpreter in interpreters) {
            val finished = try {
                ProcessBuilder(interpreter + listOf(script, "PAGResources")).directory(repositoryRoot).inheritIO().start().waitFor() == 0
            } catch (e: java.io.IOException) {
                false
            }
            if (finished && sample.exists()) { fetched = true; break }
        }
        if (!fetched) logger.warn("The PAG files were not downloaded (python3, py -3 and python all failed): the PAG tags show their titles only. Run scripts/fetch-animation-resources.py PAGResources.")
    }
}
// The iOS examples' resource bundles, used as they are (no copies in the repository): CYLTagEditorExample.bundle
// (Example-Swift) and CYLMenuExample.bundle (Example), synced into build/generated/cylBundles before every build and
// read as assets under their own folder names (<Name>.bundle/<language>.lproj/…).
val copyExampleBundles by tasks.registering(Sync::class) {
    dependsOn(fetchPAGResources)
    from("../../../Example-Swift/CYLTagEditorExample/CYLTagEditorExample.bundle") { into("CYLTagEditorExample.bundle") }
    from("../../../Example/CYLMenuExample/CYLMenuExample.bundle") { into("CYLMenuExample.bundle") }
    // CYLTabBarController's Example-PAG icons (pag-ios/*.pag), shared by the iOS examples.
    from("../../../Example-Shared/PAGResources")
    exclude("**/._*", "**/.claude/**", "**/*.md")
    into(layout.buildDirectory.dir("generated/cylBundles"))
}
// The PNGs of the menu example's asset catalog (TabBarIcon, LottieImages), used as they are: <name>@3x.png goes to
// drawable-xxhdpi, @2x to drawable-xhdpi and 1x to drawable-mdpi, so `"image": "home_normal"` finds the same picture.
// The drawable is named after the image set (`<name>.imageset`), which is the name iOS and the shared data use; the
// file inside may be named otherwise (`gray_tabbar_home_animation_lottie_placeholder.imageset/home@2x.png`: named after
// the file, the tags "Home" and "Messages" of the Lottie placeholder group found no image on Android, PR #74).
val copyExampleImages by tasks.registering(Sync::class) {
    from("../../../Example/CYLMenuExample/Assets.xcassets") {
        include("TabBarIcon/**/*.png", "LottieImages/**/*.png")
        exclude("**/._*")
    }
    includeEmptyDirs = false
    duplicatesStrategy = DuplicatesStrategy.EXCLUDE
    // Gradle does not see a change of the naming rule below (the sources are the same files), so an existing build
    // folder kept the drawables of the old rule and the fix above did not reach the app. Change this value with the rule.
    inputs.property("cylDrawableNaming", "image set name, 2")
    eachFile {
        val base = name.removeSuffix(".png")
        val (fileName, folder) = when {
            base.endsWith("@3x") -> base.removeSuffix("@3x") to "drawable-xxhdpi"
            base.endsWith("@2x") -> base.removeSuffix("@2x") to "drawable-xhdpi"
            else -> base to "drawable-mdpi"
        }
        // Only for a set whose files do not carry its name: a set that does may hold other pictures too
        // (`account_normal.imageset` has `account_normal_dark_appearance.png`), which keep their own names.
        val set = file.parentFile?.takeIf { it.name.endsWith(".imageset") }
        val setName = set?.name?.removeSuffix(".imageset")
        val namedAfterSet = set?.listFiles()?.any { it.name.removeSuffix(".png").substringBefore("@") == setName } == true
        val resourceName = if (setName != null && !namedAfterSet) setName else fileName
        path = "$folder/$resourceName.png"
    }
    into(layout.buildDirectory.dir("generated/cylRes"))
}
tasks.named("preBuild") { dependsOn(copyExampleBundles, copyExampleImages) }
