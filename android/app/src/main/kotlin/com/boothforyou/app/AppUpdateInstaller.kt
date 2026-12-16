package com.boothforyou.app

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.security.MessageDigest
import java.util.concurrent.Executors

/**
 * Pemasangan APK update lewat PackageInstaller. Android selalu meminta
 * persetujuan user (USER_ACTION_REQUIRED); semua verifikasi (path, signer,
 * package, versionCode, SHA-256) dilakukan di sini sebelum commit.
 */
class AppUpdateInstaller(
    private val activity: MainActivity,
    private val engine: FlutterEngine,
) : MethodChannel.MethodCallHandler {

    companion object {
        private const val CHANNEL = "boothforyou/app_update"
        private const val REQUEST_UNKNOWN_SOURCES = 0x55A1

        /** Abandon sesi installer sisa proses lama milik app ini. */
        fun abandonStaleSessions(context: Context) {
            try {
                val installer = context.packageManager.packageInstaller
                for (session in installer.mySessions) {
                    if (session.appPackageName == context.packageName) {
                        try {
                            installer.abandonSession(session.sessionId)
                        } catch (_: Exception) {
                        }
                    }
                }
            } catch (_: Exception) {
            }
        }

        private fun hex(bytes: ByteArray): String =
            bytes.joinToString("") { "%02x".format(it) }

        private fun sha256(bytes: ByteArray): String =
            hex(MessageDigest.getInstance("SHA-256").digest(bytes))
    }

    private val channel = MethodChannel(
        engine.dartExecutor.binaryMessenger,
        CHANNEL,
    )
    private val executor = Executors.newSingleThreadExecutor()
    private val statusAction = "${activity.packageName}.APP_UPDATE_STATUS"

    private var pendingResult: MethodChannel.Result? = null
    private var pendingApk: File? = null
    private var pendingSha: String = ""
    private var receiver: BroadcastReceiver? = null
    private var activeSessionId: Int = -1

    fun init() {
        channel.setMethodCallHandler(this)
    }

    /** Lepas receiver saat Activity hancur sebelum hasil final. */
    fun release() {
        unregisterReceiverSafely()
        pendingResult = null
        pendingApk = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "install") {
            result.notImplemented()
            return
        }
        if (pendingResult != null) {
            result.success(mapOf("status" to "failed", "message" to "busy"))
            return
        }
        val path = call.argument<String>("path")
        val sha = call.argument<String>("sha256")
        if (path == null || sha == null) {
            result.success(mapOf("status" to "invalid", "message" to "missing args"))
            return
        }
        val apk = File(path)
        if (!isInsideWorkDir(apk) || !apk.isFile) {
            result.success(mapOf("status" to "invalid", "message" to "bad path"))
            return
        }
        pendingResult = result
        pendingApk = apk
        pendingSha = sha
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !activity.packageManager.canRequestPackageInstalls()
        ) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${activity.packageName}"),
            )
            activity.startActivityForResult(intent, REQUEST_UNKNOWN_SOURCES)
            return
        }
        startInstall(apk, sha)
    }

    fun onActivityResult(requestCode: Int, resultCode: Int) {
        if (requestCode != REQUEST_UNKNOWN_SOURCES) return
        val apk = pendingApk ?: return
        if (pendingResult == null) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !activity.packageManager.canRequestPackageInstalls()
        ) {
            finish("permission_denied", "unknown sources not granted")
            return
        }
        startInstall(apk, pendingSha)
    }

    private fun isInsideWorkDir(apk: File): Boolean {
        return try {
            val dir = File(activity.cacheDir, "app-update").canonicalFile
            val file = apk.canonicalFile
            file.path.startsWith(dir.path + File.separator)
        } catch (_: Exception) {
            false
        }
    }

    private fun startInstall(apk: File, sha: String) {
        executor.execute {
            val error = validateApk(apk)
            if (error != null) {
                finish(error.first, error.second)
                return@execute
            }
            try {
                installSession(apk, sha)
            } catch (e: Exception) {
                finish("failed", e.message ?: "install error")
            }
        }
    }

    /** Null bila APK boleh dipasang; Pair(status, message) bila ditolak. */
    private fun validateApk(apk: File): Pair<String, String>? {
        val pm = activity.packageManager
        val pkg = activity.packageName
        val signFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }
        val archive = pm.getPackageArchiveInfo(apk.absolutePath, signFlags)
            ?: return "invalid" to "unreadable archive"
        if (archive.packageName != pkg) {
            return "invalid" to "package mismatch"
        }
        val installed = try {
            pm.getPackageInfo(pkg, signFlags)
        } catch (_: Exception) {
            return "invalid" to "installed package missing"
        }
        val archiveCerts = certDigests(archive, history = true)
        val installedCerts = certDigests(installed, history = false)
        if (archiveCerts.isEmpty() ||
            installedCerts.isEmpty() ||
            archiveCerts.intersect(installedCerts).isEmpty()
        ) {
            return "invalid" to "signer mismatch"
        }
        val installedVersion = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            installed.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            installed.versionCode.toLong()
        }
        val archiveVersion = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            archive.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            archive.versionCode.toLong()
        }
        if (archiveVersion < installedVersion) {
            return "invalid" to "version downgrade"
        }
        return null
    }

    private fun certDigests(info: PackageInfo, history: Boolean): Set<String> {
        val out = mutableSetOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signing = info.signingInfo ?: return out
            val sigs = when {
                history && !signing.hasMultipleSigners() ->
                    signing.signingCertificateHistory
                else -> signing.apkContentsSigners
            }
            sigs?.forEach { out.add(sha256(it.toByteArray())) }
        } else {
            @Suppress("DEPRECATION")
            info.signatures?.forEach { out.add(sha256(it.toByteArray())) }
        }
        return out
    }

    private fun installSession(apk: File, expectedSha: String) {
        val installer = activity.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(
            PackageInstaller.SessionParams.MODE_FULL_INSTALL,
        )
        params.setAppPackageName(activity.packageName)
        params.setSize(apk.length())
        params.setInstallReason(PackageManager.INSTALL_REASON_USER)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            params.setRequireUserAction(
                PackageInstaller.SessionParams.USER_ACTION_REQUIRED,
            )
        }
        val sessionId = installer.createSession(params)
        val session = installer.openSession(sessionId)
        var committed = false
        try {
            val digest = MessageDigest.getInstance("SHA-256")
            FileInputStream(apk).use { input ->
                session.openWrite("base.apk", 0, apk.length()).use { out ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        digest.update(buffer, 0, read)
                        out.write(buffer, 0, read)
                    }
                    out.flush()
                    session.fsync(out)
                }
            }
            val actual = hex(digest.digest())
            if (!actual.equals(expectedSha, ignoreCase = true)) {
                session.abandon()
                apk.delete()
                finish("checksum_mismatch", "digest mismatch")
                return
            }
            activeSessionId = sessionId
            registerReceiver()
            val intent = Intent(statusAction).setPackage(activity.packageName)
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    PendingIntent.FLAG_MUTABLE
                } else {
                    0
                }
            val pending = PendingIntent.getBroadcast(
                activity,
                sessionId,
                intent,
                flags,
            )
            session.commit(pending.intentSender)
            committed = true
        } finally {
            try {
                session.close()
            } catch (_: Exception) {
            }
            if (!committed) {
                try {
                    installer.abandonSession(sessionId)
                } catch (_: Exception) {
                }
            }
        }
    }

    private fun registerReceiver() {
        unregisterReceiverSafely()
        val filter = IntentFilter(statusAction)
        val r = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                handleStatus(intent)
            }
        }
        receiver = r
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            activity.registerReceiver(r, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            activity.registerReceiver(r, filter)
        }
    }

    private fun unregisterReceiverSafely() {
        val r = receiver ?: return
        receiver = null
        try {
            activity.unregisterReceiver(r)
        } catch (_: IllegalArgumentException) {
        }
    }

    private fun handleStatus(intent: Intent?) {
        if (intent == null) return
        val status = intent.getIntExtra(
            PackageInstaller.EXTRA_STATUS,
            PackageInstaller.STATUS_FAILURE,
        )
        when (status) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                val confirm: Intent? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(
                        Intent.EXTRA_INTENT,
                        Intent::class.java,
                    )
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra(Intent.EXTRA_INTENT) as? Intent
                }
                if (confirm == null) {
                    abandonActive()
                    finish("failed", "missing confirm intent")
                    return
                }
                activity.runOnUiThread {
                    try {
                        activity.startActivity(confirm)
                    } catch (e: Exception) {
                        abandonActive()
                        finish("failed", e.message ?: "confirm failed")
                    }
                }
            }
            PackageInstaller.STATUS_SUCCESS -> finish("installed", "")
            PackageInstaller.STATUS_FAILURE_ABORTED -> {
                abandonActive()
                finish("cancelled", "aborted")
            }
            else -> {
                val message = intent.getStringExtra(
                    PackageInstaller.EXTRA_STATUS_MESSAGE,
                ) ?: "status $status"
                abandonActive()
                finish("failed", message)
            }
        }
    }

    private fun abandonActive() {
        val id = activeSessionId
        if (id < 0) return
        activeSessionId = -1
        try {
            activity.packageManager.packageInstaller.abandonSession(id)
        } catch (_: Exception) {
        }
    }

    private fun finish(status: String, message: String) {
        activity.runOnUiThread {
            val result = pendingResult
            pendingResult = null
            pendingApk = null
            pendingSha = ""
            unregisterReceiverSafely()
            result?.success(mapOf("status" to status, "message" to message))
        }
    }
}
