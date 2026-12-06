package com.hspark.shiftmate

import android.content.ClipData
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.StatFs
import android.provider.Settings
import androidx.core.content.FileProvider
import com.android.apksig.ApkVerifier
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors

/** 직접 배포 변형에서만 생성하며, 현재 설치 앱과 일치하는 상위 빌드만 검증한다. */
internal class ApkUpdateInstaller(
    private val activity: MainActivity,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, "com.hspark.shiftmate/apk_update")
    private val worker = Executors.newSingleThreadExecutor()
    private val updates_dir = File(activity.cacheDir.canonicalFile, "updates")
    @Volatile private var closed = false

    init {
        channel.setMethodCallHandler(::handleCall)
    }

    private class UpdateFailure(val code: String) : Exception()

    private fun fail(code: String): Nothing = throw UpdateFailure(code)

    private fun handleCall(call: MethodCall, result: MethodChannel.Result) {
        if (closed) {
            result.error("installer_unavailable", null, null)
            return
        }
        when (call.method) {
            "canRequestInstall" -> safely(result) { canRequestInstall() }
            "openInstallSourceSettings" -> safely(result) {
                if (Build.VERSION.SDK_INT >= 26 && !canRequestInstall()) {
                    activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                        Uri.parse("package:${activity.packageName}")))
                }
                null
            }
            "requestInstall" -> worker.execute {
                try {
                    val apk = verifyApk(call)
                    activity.runOnUiThread {
                        safely(result) {
                            if (closed || activity.isFinishing || activity.isDestroyed ||
                                !activity.hasWindowFocus()) fail("installer_unavailable")
                            if (!canRequestInstall()) fail("permission_denied")
                            val uri = FileProvider.getUriForFile(
                                activity, "${activity.packageName}.apk_update_files", apk,
                            )
                            val intent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/vnd.android.package-archive")
                                clipData = ClipData.newRawUri("ShiftMate update", uri)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            // 시스템 설치 UI의 사용자 승인이 필요하다. 반환은 설치 완료가 아니다.
                            val install_activity = activity.packageManager.resolveActivity(
                                intent, PackageManager.MATCH_SYSTEM_ONLY or PackageManager.MATCH_DEFAULT_ONLY,
                            )?.activityInfo ?: fail("installer_unavailable")
                            intent.component = ComponentName(install_activity.packageName, install_activity.name)
                            activity.startActivity(intent)
                            null
                        }
                    }
                } catch (error: Exception) {
                    replyError(result, error)
                }
            }
            "getInstalledAppInfo", "prepareDownload", "verifyApk", "discardFile" ->
                worker.execute {
                    try {
                        val value = when (call.method) {
                            "getInstalledAppInfo" -> installedInfo()
                            "prepareDownload" -> prepareDownload(number(call, "size_bytes"))
                            "verifyApk" -> { verifyApk(call); null }
                            else -> {
                                val file = checkedFile(call)
                                if (file.exists() && !file.delete()) fail("integrity_failed")
                                null
                            }
                        }
                        activity.runOnUiThread { result.success(value) }
                    } catch (error: Exception) {
                        replyError(result, error)
                    }
                }
            else -> result.notImplemented()
        }
    }

    private fun safely(result: MethodChannel.Result, action: () -> Any?) {
        try {
            result.success(action())
        } catch (error: Exception) {
            result.error((error as? UpdateFailure)?.code ?: "installer_unavailable", null, null)
        }
    }

    private fun replyError(result: MethodChannel.Result, error: Exception) {
        activity.runOnUiThread {
            result.error((error as? UpdateFailure)?.code ?: "installer_unavailable", null, null)
        }
    }

    private fun canRequestInstall(): Boolean =
        Build.VERSION.SDK_INT < 26 || activity.packageManager.canRequestPackageInstalls()

    private fun number(call: MethodCall, key: String): Long {
        val value = call.argument<Any>(key)
        return when (value) {
            is Int -> value.toLong()
            is Long -> value
            else -> fail("integrity_failed")
        }
    }

    private fun checkedFile(call: MethodCall): File {
        val path = call.argument<String>("path") ?: fail("integrity_failed")
        val file = File(path)
        val root = updates_dir.canonicalFile
        if (root.parentFile != activity.cacheDir.canonicalFile ||
            root != updates_dir.absoluteFile ||
            file.canonicalFile != file.absoluteFile ||
            file.canonicalFile.parentFile != root ||
            !Regex("shiftmate-update-[0-9]+\\.apk").matches(file.name)) {
            fail("integrity_failed")
        }
        return file
    }

    private fun prepareDownload(size_bytes: Long): String {
        if (size_bytes <= 0 || size_bytes > 536870912L) fail("integrity_failed")
        if (!updates_dir.exists() && !updates_dir.mkdirs()) fail("insufficient_storage")
        if (updates_dir.canonicalFile != updates_dir.absoluteFile) fail("integrity_failed")
        // 설치 UI가 읽고 있는 파일을 삭제하지 않도록 과거 작업만 정리한다.
        val cutoff = System.currentTimeMillis() - 24L * 60 * 60 * 1000
        updates_dir.listFiles()?.filter { file ->
            file.isFile && file.canonicalFile == file.absoluteFile &&
                Regex("shiftmate-update-[0-9]+\\.apk").matches(file.name) &&
                file.lastModified() < cutoff
        }?.forEach { it.delete() }
        if (StatFs(updates_dir.path).availableBytes < size_bytes + 16L * 1024 * 1024) {
            fail("insufficient_storage")
        }
        return try {
            File.createTempFile("shiftmate-update-", ".apk", updates_dir).absolutePath
        } catch (_: Exception) {
            fail("insufficient_storage")
        }
    }

    @Suppress("DEPRECATION")
    private fun currentPackage(): PackageInfo = activity.packageManager.getPackageInfo(
        activity.packageName,
        if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES
        else PackageManager.GET_SIGNATURES,
    )

    @Suppress("DEPRECATION")
    private fun buildNumber(info: PackageInfo): Long =
        if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()

    private fun digest(bytes: ByteArray): String =
        MessageDigest.getInstance("SHA-256").digest(bytes).toHex()

    private fun ByteArray.toHex(): String = joinToString("") { "%02x".format(it.toInt() and 0xff) }

    @Suppress("DEPRECATION")
    private fun currentSigner(info: PackageInfo): String {
        val signatures = if (Build.VERSION.SDK_INT >= 28) {
            val signing = info.signingInfo ?: fail("signature_mismatch")
            if (signing.hasMultipleSigners() ||
                signing.signingCertificateHistory?.size != 1) fail("signature_mismatch")
            signing.apkContentsSigners
        } else info.signatures
        return digest(signatures?.singleOrNull()?.toByteArray() ?: fail("signature_mismatch"))
    }

    private fun installedInfo(): Map<String, Any> {
        val info = currentPackage()
        return mapOf(
            "package_name" to info.packageName,
            "version" to (info.versionName ?: fail("version_mismatch")),
            "build_number" to buildNumber(info),
            "signing_certificate_sha256" to currentSigner(info),
        )
    }

    @Suppress("DEPRECATION")
    private fun verifyApk(call: MethodCall): File {
        val file = checkedFile(call)
        val size = number(call, "apk_size_bytes")
        val build = number(call, "latest_build_number")
        val version = call.argument<String>("latest_version") ?: fail("version_mismatch")
        val expected_hash = call.argument<String>("apk_sha256")
        val expected_signer = call.argument<String>("apk_signing_certificate_sha256")
        if (size <= 0 || size > 536870912L || !file.isFile || file.length() != size) {
            fail("integrity_failed")
        }
        if (call.argument<String>("apk_package_name") != activity.packageName ||
            activity.packageName != "com.hspark.shiftmate") fail("package_mismatch")
        val current = currentPackage()
        if (build <= buildNumber(current) || build > Int.MAX_VALUE) fail("version_mismatch")
        val trusted_signer = currentSigner(current)
        if (expected_signer != trusted_signer) fail("signature_mismatch")
        val hash = MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                hash.update(buffer, 0, read)
            }
        }
        if (hash.digest().toHex() != expected_hash) fail("integrity_failed")
        // archive metadata만으로 서명을 신뢰하지 않고 실제 APK 서명을 확인한다.
        val verification = try {
            ApkVerifier.Builder(file)
                .setMinCheckedPlatformVersion(Build.VERSION.SDK_INT)
                .setMaxCheckedPlatformVersion(Build.VERSION.SDK_INT)
                .build().verify()
        } catch (_: Exception) {
            fail("signature_mismatch")
        } catch (_: LinkageError) {
            fail("signature_mismatch")
        }
        if (!verification.isVerified ||
            verification.signingCertificateLineage != null ||
            verification.signerCertificates.size != 1 ||
            digest(verification.signerCertificates.single().encoded) != trusted_signer) {
            fail("signature_mismatch")
        }
        val archive = activity.packageManager.getPackageArchiveInfo(file.path, 0)
            ?: fail("integrity_failed")
        if (archive.packageName != current.packageName) fail("package_mismatch")
        if (archive.versionName != version || buildNumber(archive) != build) fail("version_mismatch")
        return file
    }

    fun close() {
        closed = true
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }
}

/** APK 전용 provider: 다른 플러그인의 파일 공유 provider와 분리한다. */
class ApkUpdateFileProvider : FileProvider()
