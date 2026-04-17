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
    val setNamespaceAction = {
        if (project.hasProperty("android")) {
            val android = project.extensions.getByName("android")
            try {
                val namespaceMethod = android.javaClass.getMethod("getNamespace")
                val setNamespaceMethod = android.javaClass.getMethod("setNamespace", String::class.java)
                
                if (namespaceMethod.invoke(android) == null) {
                    var pkg: String? = null
                    val manifestFile = project.file("src/main/AndroidManifest.xml")
                    if (manifestFile.exists()) {
                        val manifestContent = manifestFile.readText()
                        val match = Regex("package=\"([^\"]+)\"").find(manifestContent)
                        pkg = match?.groupValues?.get(1)
                    }
                    if (pkg == null) {
                        pkg = "com.asthmacare." + project.name.replace("-", "_").replace(".", "_")
                    }
                    setNamespaceMethod.invoke(android, pkg)
                }
            } catch (e: Exception) {
                // Ignore
            }
        }
    }
    if (project.state.executed) {
        setNamespaceAction()
    } else {
        project.afterEvaluate { setNamespaceAction() }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
