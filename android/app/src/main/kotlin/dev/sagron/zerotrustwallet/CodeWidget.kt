package dev.sagron.zerotrustwallet

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.view.View
import android.widget.RemoteViews
import java.io.File

/**
 * The membership card widget: one card's barcode, drawn by the app into
 * files/home_widget/ (code.png, title.txt) only while "Show details on the
 * home screen" is on. Without them it shows the lock and a hint. Tapping it
 * opens the app.
 */
class CodeWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, views(context))
    }

    companion object {
        private fun dir(context: Context) = File(context.filesDir, "home_widget")

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, CodeWidget::class.java))
            if (ids.isEmpty()) return
            val views = views(context)
            for (id in ids) manager.updateAppWidget(id, views)
        }

        private fun views(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_code)
            val picture = File(dir(context), "code.png")
            val title = File(dir(context), "title.txt")
            val bitmap = if (picture.exists()) {
                try {
                    BitmapFactory.decodeFile(picture.path)
                } catch (error: Exception) {
                    null
                }
            } else {
                null
            }
            if (bitmap != null) {
                views.setImageViewBitmap(R.id.widget_code, bitmap)
                views.setViewVisibility(R.id.widget_code, View.VISIBLE)
                views.setViewVisibility(R.id.widget_empty, View.GONE)
                val name = if (title.exists()) title.readText().trim() else ""
                views.setTextViewText(R.id.widget_title, name.ifEmpty { "ZT Wallet" })
                views.setContentDescription(R.id.widget_code, name.ifEmpty { "ZT Wallet" })
            } else {
                views.setViewVisibility(R.id.widget_code, View.GONE)
                views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
                views.setTextViewText(R.id.widget_title, "ZT Wallet")
            }
            val open = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            val pending = PendingIntent.getActivity(
                context,
                0,
                open,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pending)
            return views
        }
    }
}
