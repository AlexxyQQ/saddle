buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // reactive_ble_mobile pins protobuf-gradle-plugin 0.9.4, which cannot
        // configure AGP 9 variants. The root classpath wins over a plugin's own.
        classpath("com.google.protobuf:protobuf-gradle-plugin:0.10.1")
    }
}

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
