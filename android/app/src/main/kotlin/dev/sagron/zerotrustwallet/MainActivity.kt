package dev.sagron.zerotrustwallet

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.CalendarContract
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The only screen of ZT Wallet. The channel also turns the screen up to
 * full brightness while a barcode is shown, draws PDF scans' pages, and
 * answers ZT Keyboard and ZT Browser (see [TextPick]).
 *
 * FlutterFragmentActivity, not FlutterActivity: the biometric prompt
 * (local_auth) needs a FragmentActivity.
 */
class MainActivity : FlutterFragmentActivity() {
    // Screenshots, screen recordings, casts and the recent-apps preview are
    // blocked by the core's screen guard (on by default here, see
    // bz.zerotrust.core.SCREEN_GUARD in the manifest). The activity does not
    // set FLAG_SECURE itself, so "Allow screenshots" in Settings is obeyed.

    /** A pass opened or shared with the app, until Dart takes it. */
    private var incoming: Uri? = null

    /** What ZT Keyboard or ZT Browser waits for the user to pick here (see [TextPick]). */
    private var pick: Map<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (TextPick.isPick(intent)) {
            // Only another Zero-Trust app may ask; anyone else gets nothing.
            if (TextPick.callerAllowed(this)) pick = TextPick.request(intent)
            else TextPick.answer(this, null, null)
            return
        }
        if (savedInstanceState == null) remember(intent)
    }

    override fun onNewIntent(intent: Intent) {
        // A pick request is only honoured when it opens its own screen (onCreate), where
        // Android tells who is asking.
        if (TextPick.isPick(intent)) return
        super.onNewIntent(intent)
        remember(intent)
    }

    private fun remember(intent: Intent?) {
        incoming = when (intent?.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> if (Build.VERSION.SDK_INT >= 33) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_STREAM)
            }
            else -> null
        } ?: incoming
    }

    /** The pass's bytes, at most 10 MB; null when there is none. */
    private fun takeIncoming(): ByteArray? {
        val uri = incoming ?: return null
        incoming = null
        return try {
            contentResolver.openInputStream(uri)?.use { input ->
                val out = java.io.ByteArrayOutputStream()
                val buffer = ByteArray(64 * 1024)
                var total = 0
                while (true) {
                    val n = input.read(buffer)
                    if (n < 0) break
                    total += n
                    if (total > 10 * 1024 * 1024) return null
                    out.write(buffer, 0, n)
                }
                out.toByteArray()
            }
        } catch (error: Exception) {
            null
        }
    }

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
                    "addToCalendar" -> {
                        val allDay = call.argument<Boolean>("allDay") == true
                        val insert = Intent(Intent.ACTION_INSERT)
                            .setData(CalendarContract.Events.CONTENT_URI)
                            .putExtra(CalendarContract.Events.TITLE, call.argument<String>("title"))
                            .putExtra(
                                CalendarContract.EXTRA_EVENT_BEGIN_TIME,
                                call.argument<Number>("beginMs")?.toLong() ?: 0L,
                            )
                            .putExtra(
                                CalendarContract.EXTRA_EVENT_END_TIME,
                                call.argument<Number>("endMs")?.toLong() ?: 0L,
                            )
                            .putExtra(CalendarContract.EXTRA_EVENT_ALL_DAY, allDay)
                        call.argument<String>("location")?.let {
                            insert.putExtra(CalendarContract.Events.EVENT_LOCATION, it)
                        }
                        try {
                            startActivity(insert)
                            result.success(true)
                        } catch (error: ActivityNotFoundException) {
                            result.success(false)
                        }
                    }
                    "takeIncomingFile" -> result.success(if (pick != null) null else takeIncoming())
                    "pickRequest" -> result.success(pick)
                    "finishPick" -> {
                        if (pick != null) {
                            pick = null
                            TextPick.answer(
                                this,
                                call.argument<String>("text"),
                                call.argument<Map<String, String>>("card"),
                            )
                        }
                        result.success(null)
                    }
                    "refreshWidget" -> {
                        CodeWidget.refresh(applicationContext)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
