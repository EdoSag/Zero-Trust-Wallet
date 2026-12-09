package dev.sagron.zerotrustwallet

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager

/**
 * ZT Keyboard and ZT Browser ask ZT Wallet for a card detail (WL4): the keyboard's
 * "Insert from ZT apps" key and its card chip, and the browser's "Fill card".
 *
 * Only a Zero-Trust app may ask. All of them are signed with the same key, so the caller
 * must carry this app's own signature; anyone else is turned away before anything is
 * shown. The answer is only what the user picked, after the vault was unlocked as usual
 * and the fingerprint or password was asked again.
 *
 * - No category: the keyboard's insert key. The user picks any detail of any item; it comes
 *   back alone in [EXTRA_TEXT].
 * - [CATEGORY_CARD] with [EXTRA_CARD_FIELD] = `number`, `expiry`, `expiryMonth`,
 *   `expiryYear`, `cvv` or `name`: the keyboard's card chip. The user picks a payment card;
 *   that one detail comes back in [EXTRA_TEXT].
 * - [CATEGORY_CARD] with [EXTRA_CARD_FIELD] = `all`: the browser's "Fill card". The user
 *   picks a payment card; the card number is in [EXTRA_TEXT] and every detail in the
 *   `CARD_*` extras (the security code only when it is kept on this phone).
 */
object TextPick {
    const val ACTION = "bz.zerotrust.action.PICK_TEXT"
    const val CATEGORY_CARD = "bz.zerotrust.category.CARD"
    const val EXTRA_TEXT = "bz.zerotrust.extra.TEXT"
    const val EXTRA_CARD_FIELD = "bz.zerotrust.extra.CARD_FIELD"
    private const val CARD_EXTRA = "bz.zerotrust.extra.CARD_"
    private val FIELDS = setOf("number", "expiry", "expiryMonth", "expiryYear", "cvv", "name", "all")

    fun isPick(intent: Intent?): Boolean = intent?.action == ACTION

    /** What Dart's pick screen is asked for: `{"card": field}`, or `{}` for any detail. */
    fun request(intent: Intent): Map<String, String> {
        if (intent.categories?.contains(CATEGORY_CARD) != true) return emptyMap()
        val field = intent.getStringExtra(EXTRA_CARD_FIELD)?.takeIf { it in FIELDS } ?: "number"
        return mapOf("card" to field)
    }

    /**
     * Whether [activity] was opened, for an answer, by an app signed with this app's key.
     * Android only names the caller when it waits for an answer, and that name cannot be
     * faked by the caller.
     */
    fun callerAllowed(activity: Activity): Boolean {
        val caller = activity.callingPackage ?: return false
        if (caller == activity.packageName) return false
        return try {
            activity.packageManager.checkSignatures(activity.packageName, caller) ==
                PackageManager.SIGNATURE_MATCH
        } catch (error: Exception) {
            false
        }
    }

    /**
     * Answers with [text] and, for "Fill card", the card's [card] details (keys `NUMBER`,
     * `EXPIRY_MONTH`, `EXPIRY_YEAR`, `NAME`, `CVV`), and closes the screen. Nothing picked:
     * cancelled.
     */
    fun answer(activity: Activity, text: String?, card: Map<String, String>?) {
        if (text.isNullOrEmpty()) {
            activity.setResult(Activity.RESULT_CANCELED)
        } else {
            val data = Intent().putExtra(EXTRA_TEXT, text)
            card?.forEach { (key, value) ->
                if (value.isNotEmpty()) data.putExtra(CARD_EXTRA + key, value)
            }
            activity.setResult(Activity.RESULT_OK, data)
        }
        activity.finish()
    }
}
