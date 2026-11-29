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

// CameraX 1.5.x needs concurrent-futures on the compile classpath.
// The camera_android_camerax plugin doesn't declare it, so inject it here.
subprojects {
    plugins.withType<com.android.build.gradle.BasePlugin> {
        project.dependencies.add(
            "implementation",
            "androidx.concurrent:concurrent-futures:1.2.0"
        )
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
