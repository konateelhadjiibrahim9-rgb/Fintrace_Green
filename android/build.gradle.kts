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

    // integration_test declares dynamic AndroidX Test versions (1.2+ / 3.3+).
    // Keep resolution reproducible without editing the Flutter SDK cache. These
    // versions are the exact artifacts already resolved for this project.
    configurations.configureEach {
        resolutionStrategy {
            force("androidx.test:runner:1.3.0")
            force("androidx.test:rules:1.2.0")
            force("androidx.test.espresso:espresso-core:3.3.0")
        }
    }
    
    // Force JVM target compatibility for all subprojects
    tasks.withType<JavaCompile> {
        sourceCompatibility = "17"
        targetCompatibility = "17"
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
