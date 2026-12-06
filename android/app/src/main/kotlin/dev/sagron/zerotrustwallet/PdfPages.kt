package dev.sagron.zerotrustwallet

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.SecureRandom

/**
 * Draws the pages of a PDF scan (a policy, a ticket) as JPEG pictures with
 * Android's own renderer, so the app can show them and read their text.
 * The PDF is written to the app's own cache for the renderer to open and
 * deleted straight after.
 */
object PdfPages {
    /** Wide enough to read a page's small print. */
    private const val WIDTH = 1600

    fun render(context: Context, bytes: ByteArray, maxPages: Int): List<ByteArray> {
        val dir = File(context.cacheDir, "pdf_pages").apply { mkdirs() }
        val name = ByteArray(16).also { SecureRandom().nextBytes(it) }
            .joinToString("") { "%02x".format(it) }
        val file = File(dir, "$name.pdf")
        try {
            file.writeBytes(bytes)
            ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
                PdfRenderer(fd).use { renderer ->
                    val pages = mutableListOf<ByteArray>()
                    for (i in 0 until minOf(renderer.pageCount, maxPages)) {
                        renderer.openPage(i).use { page ->
                            val scale = WIDTH.toFloat() / page.width
                            val height = (page.height * scale).toInt().coerceAtLeast(1)
                            val bitmap = Bitmap.createBitmap(WIDTH, height, Bitmap.Config.ARGB_8888)
                            bitmap.eraseColor(Color.WHITE)
                            page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                            val out = ByteArrayOutputStream()
                            bitmap.compress(Bitmap.CompressFormat.JPEG, 85, out)
                            bitmap.recycle()
                            pages.add(out.toByteArray())
                        }
                    }
                    return pages
                }
            }
        } finally {
            file.delete()
        }
    }
}
