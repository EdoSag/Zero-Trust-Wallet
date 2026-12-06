package dev.sagron.zerotrustwallet

import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The only screen of ZT Wallet. The channel also turns the screen up to
 * full brightness while a barcode is shown, and draws PDF scans' pages.
 *
 * FlutterFragmentActivity, not FlutterActivity: the biometric prompt
 * (local_auth) needs a FragmentActivity.
 */
class MainActivity : FlutterFragmentActivity() {
    // Screenshots, screen recordings, casts and the recent-apps preview are
    // blocked by the core's screen guard (on by default here, see
    // bz.zerotrust.core.SCREEN_GUARD in the manifest). The activity does not
    // set FLAG_SECURE itself, so "Allow screenshots" in Settings is obeyed.

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zt_wallet/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "copyPrivately" -> {
                        PrivateClipboard.copy(
                            applicationContext,
                            call.argument<String>("text").orEmpty(),
                            call.argument<Number>("clearAfterMs")?.toLong(),
                        )
                        result.success(null)
                    }
                    "setBrightness" -> {
                        val full = call.argument<Boolean>("full") == true
                        window.attributes = window.attributes.apply {
                            screenBrightness = if (full) {
                                WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL
                            } else {
                                WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                            }
                        }
                        result.success(null)
                    }
                    "renderPdf" -> {
                        val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                        val maxPages = call.argument<Number>("maxPages")?.toInt() ?: 20
                        // Off the main thread: a long PDF takes a moment.
                        Thread {
                            val pages = try {
                                PdfPages.render(applicationContext, bytes, maxPages)
                            } catch (error: Exception) {
                                // Not a PDF, or locked with a password.
                                emptyList()
                            }
                            runOnUiThread { result.success(pages) }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
