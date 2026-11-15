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
// Older plugins (Porcupine's porcupine_flutter and flutter_voice_processor
// compile against API 31) cannot use the current AndroidX libraries, which
// need API 34+. Raise their compile SDK to the app's; their minSdk and
// behaviour are unchanged. Registered before evaluationDependsOn below, so
// it runs when each plugin has been configured.
subprojects {
    afterEvaluate {
        extensions.findByType<com.android.build.gradle.LibraryExtension>()?.apply {
            val current = compileSdk ?: 0
            if (current in 1..33) compileSdk = 36
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
