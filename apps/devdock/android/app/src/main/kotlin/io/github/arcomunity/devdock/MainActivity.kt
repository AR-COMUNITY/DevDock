package io.github.arcomunity.devdock

import android.net.Uri
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/** A FragmentActivity because the biometric prompt needs one. */
class MainActivity : FlutterFragmentActivity() {
    private class Pending(val bytes: ByteArray, val result: MethodChannel.Result)

    private var pending: Pending? = null

    private val createDocument =
        registerForActivityResult(ActivityResultContracts.CreateDocument("application/json")) { uri ->
            val save = pending ?: return@registerForActivityResult
            pending = null
            if (uri == null) save.result.success(false) else write(uri, save)
        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Saves a backup through the system file dialog. file_selector has no
        // save dialog on Android.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "devdock/backup")
            .setMethodCallHandler { call, result ->
                val name = call.argument<String>("name")
                val bytes = call.argument<ByteArray>("bytes")
                when {
                    call.method != "save" -> result.notImplemented()
                    name == null || bytes == null || pending != null ->
                        result.error("unavailable", null, null)
                    else -> {
                        pending = Pending(bytes, result)
                        try {
                            createDocument.launch(name)
                        } catch (e: RuntimeException) {
                            // For example, a device without a file manager.
                            pending = null
                            result.error("unavailable", null, null)
                        }
                    }
                }
            }
    }

    private fun write(uri: Uri, save: Pending) = thread {
        val written = try {
            // "wt" also truncates when an existing file was chosen.
            contentResolver.openOutputStream(uri, "wt")?.use { it.write(save.bytes) } != null
        } catch (e: Exception) {
            false
        }
        runOnUiThread {
            if (written) save.result.success(true) else save.result.error("write", null, null)
        }
    }
}
