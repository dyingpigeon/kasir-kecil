// // android/build.gradle.kts (ROOT)
// plugins {
//     // Tambahkan ini agar semua sub-modul tahu versi plugin yang harus dipakai
//     id("com.android.application") version "8.5.0" apply false
//     id("com.android.library") version "8.5.0" apply false
//     id("org.jetbrains.kotlin.android") version "1.9.24" apply false
//     id("dev.flutter.flutter-gradle-plugin") version "1.0.0" apply false
// }

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// ... sisanya (newBuildDir, subprojects, clean) tetap sama ...

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// Skrip untuk menambal package lawas yang belum punya namespace di AGP 8+
// Skrip penambal namespace yang aman dari siklus (Lifecycle-safe)
subprojects {
    pluginManager.withPlugin("com.android.library") {
        configure<com.android.build.gradle.LibraryExtension> {
            if (namespace == null) {
                namespace = project.group.toString()
            }
        }
    }
}