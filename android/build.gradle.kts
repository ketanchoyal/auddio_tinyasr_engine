import java.net.URL
import java.security.MessageDigest
import java.util.Properties

plugins {
    id("com.android.library")
}

val releaseProps = Properties().apply {
    file("../release.properties").inputStream().use { load(it) }
}
fun releaseProp(key: String): String =
    releaseProps.getProperty(key) ?: error("release.properties missing '$key'")

val RELEASE_TAG = releaseProp("RELEASE_TAG")
val RELEASE_REPO = releaseProp("RELEASE_REPO")

group = "app.audiio.auddio_tinyasr_engine"
version = RELEASE_TAG.removePrefix("tinyasr-v")

android {
    namespace = "app.audiio.auddio_tinyasr_engine"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a", "x86_64")
        }
    }
}

val downloadTinyAsrLibraries = tasks.register("downloadTinyAsrLibraries") {
    val abis = mapOf(
        "arm64-v8a" to mapOf(
            "asset" to "libauddio_tinyasr-arm64-v8a.so",
            "sha256" to releaseProp("SHA_ANDROID_ARM64_V8A"),
        ),
        "armeabi-v7a" to mapOf(
            "asset" to "libauddio_tinyasr-armeabi-v7a.so",
            "sha256" to releaseProp("SHA_ANDROID_ARMEABI_V7A"),
        ),
        "x86_64" to mapOf(
            "asset" to "libauddio_tinyasr-x86_64.so",
            "sha256" to releaseProp("SHA_ANDROID_X86_64"),
        ),
    )

    val jniLibsDir = project.layout.projectDirectory.dir("src/main/jniLibs").asFile

    doLast {
        fun sha256Of(file: File): String {
            val digest = MessageDigest.getInstance("SHA-256")
            file.inputStream().use { input ->
                val buf = ByteArray(8192)
                var read = input.read(buf)
                while (read != -1) {
                    digest.update(buf, 0, read)
                    read = input.read(buf)
                }
            }
            return digest.digest().joinToString("") { "%02x".format(it) }
        }

        abis.forEach { (abi, info) ->
            val asset = info.getValue("asset")
            val expectedSha = info.getValue("sha256")
            val targetDir = File(jniLibsDir, abi).apply { mkdirs() }
            val targetFile = File(targetDir, "libauddio_tinyasr.so")

            if (targetFile.exists() && expectedSha == "PENDING_RELEASE") {
                logger.lifecycle("Using locally built ${targetFile.path}")
                return@forEach
            }
            if (expectedSha == "PENDING_RELEASE") {
                throw GradleException(
                    "auddio_tinyasr_engine release checksum for $abi is PENDING_RELEASE. " +
                        "Build locally with native/scripts/build_android.sh and copy to " +
                        "${targetFile.path}, or run native/scripts/release.sh."
                )
            }
            if (targetFile.exists() && sha256Of(targetFile).equals(expectedSha, ignoreCase = true)) {
                return@forEach
            }

            val url = "https://github.com/$RELEASE_REPO/releases/download/$RELEASE_TAG/$asset"
            logger.lifecycle("Downloading $asset from $url...")
            val tmpFile = File(targetDir, "$asset.tmp")
            URL(url).openStream().use { input ->
                tmpFile.outputStream().use { output -> input.copyTo(output) }
            }
            val actualSha = sha256Of(tmpFile)
            if (!actualSha.equals(expectedSha, ignoreCase = true)) {
                tmpFile.delete()
                throw GradleException(
                    "SHA-256 mismatch for $asset: expected $expectedSha, got $actualSha"
                )
            }
            if (targetFile.exists()) targetFile.delete()
            tmpFile.renameTo(targetFile)
        }
    }
}

tasks.named("preBuild").configure {
    dependsOn(downloadTinyAsrLibraries)
}
