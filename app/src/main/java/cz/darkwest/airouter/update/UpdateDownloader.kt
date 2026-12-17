package cz.darkwest.airouter.update

import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Environment
import cz.darkwest.airouter.BuildConfig
import cz.darkwest.airouter.report.AppLog
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch

/**
 * Aktualizace stejně jako v Grafáři: bez oprávnění instalovat aplikace (kvůli Play Protect).
 * APK stáhne systémový DownloadManager do Stažených, instalaci potvrdí uživatel v systému
 * a nová verze při prvním spuštění stažený soubor sama smaže.
 */
class UpdateDownloader(private val ctx: Context, private val scope: CoroutineScope) {
    private val pr = ctx.getSharedPreferences("upd", Context.MODE_PRIVATE)
    private val _status = MutableStateFlow<String?>(null)
    val status: StateFlow<String?> = _status

    private fun dm(): DownloadManager? = ctx.getSystemService(DownloadManager::class.java)

    /** Po aktualizaci smaže stažený instalační soubor (i ze Stažených). */
    fun cleanup() {
        try {
            val id = pr.getLong("id", -1L)
            if (id < 0) return
            if (BuildConfig.VERSION_CODE >= pr.getLong("target", Long.MAX_VALUE)) {
                dm()?.remove(id)
                pr.edit().clear().apply()
                AppLog.d("update", "verze ${BuildConfig.VERSION_CODE} nainstalována, stažený soubor smazán")
            }
        } catch (e: Exception) {
            AppLog.e("update", e)
        }
    }

    private fun state(dm: DownloadManager, id: Long): Int = try {
        dm.query(DownloadManager.Query().setFilterById(id))?.use { c ->
            if (c.moveToFirst()) c.getInt(c.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS)) else -1
        } ?: -1
    } catch (e: Exception) { -1 }

    /** @return false, když stažení nejde spustit (pak se použije prohlížeč). */
    fun start(info: UpdateInfo): Boolean = try {
        val dm = dm() ?: throw IllegalStateException("DownloadManager chybí")
        val old = pr.getLong("id", -1L)
        val target = info.number.toLong()
        var reuse = false
        if (old >= 0) {
            val st = state(dm, old)
            val same = pr.getLong("target", -1L) == target
            if (same && st in listOf(DownloadManager.STATUS_SUCCESSFUL, DownloadManager.STATUS_RUNNING,
                    DownloadManager.STATUS_PENDING, DownloadManager.STATUS_PAUSED)) {
                reuse = true
                if (st == DownloadManager.STATUS_SUCCESSFUL) downloaded() else watch(dm, old)
            } else {
                try { dm.remove(old) } catch (e: Exception) { }
            }
        }
        if (!reuse) {
            val req = DownloadManager.Request(Uri.parse(info.apkUrl))
                .setTitle("Eldorador – aktualizace ${info.tag}")
                .setDescription("Klepni a dej Aktualizovat")
                .setMimeType("application/vnd.android.package-archive")
                .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                .setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, "eldorador-$target.apk")
            val id = dm.enqueue(req)
            pr.edit().putLong("id", id).putLong("target", target).apply()
            AppLog.d("update", "stahuji ${info.tag} (id $id)")
            _status.value = "Stahuji novou verzi…"
            watch(dm, id)
        }
        true
    } catch (e: Exception) {
        AppLog.e("update", e)
        false
    }

    private fun watch(dm: DownloadManager, id: Long) {
        scope.launch(Dispatchers.IO) {
            repeat(1200) {
                try {
                    dm.query(DownloadManager.Query().setFilterById(id))?.use { c ->
                        if (!c.moveToFirst()) { _status.value = "Stahování bylo zrušeno."; return@launch }
                        val st = c.getInt(c.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                        val done = c.getLong(c.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
                        val tot = c.getLong(c.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
                        when (st) {
                            DownloadManager.STATUS_SUCCESSFUL -> { downloaded(); return@launch }
                            DownloadManager.STATUS_FAILED -> {
                                AppLog.d("update", "stažení selhalo, důvod " + c.getInt(c.getColumnIndexOrThrow(DownloadManager.COLUMN_REASON)))
                                _status.value = "Stažení se nepovedlo. Zkus to znovu."
                                return@launch
                            }
                            else -> if (tot > 0) _status.value = "Stahuji novou verzi… ${done * 100 / tot} %"
                        }
                    }
                } catch (e: Exception) { }
                delay(500)
            }
        }
    }

    private fun downloaded() {
        AppLog.d("update", "staženo")
        _status.value = "Staženo. Klepni na eldorador-…apk ve Stažených (nebo na oznámení) a dej Aktualizovat. Soubor se po instalaci sám smaže."
        openDownloads()
    }

    fun openDownloads() {
        try {
            ctx.startActivity(Intent(DownloadManager.ACTION_VIEW_DOWNLOADS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (e: Exception) {
            AppLog.d("update", "nelze otevřít Stažené: ${e.message}")
        }
    }
}
