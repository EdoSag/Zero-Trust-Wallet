package dev.sagron.zerotrustwallet

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The only screen of ZT Wallet.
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
                    else -> result.notImplemented()
                }
            }
    }
}
