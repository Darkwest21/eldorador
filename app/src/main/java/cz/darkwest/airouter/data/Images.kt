package cz.darkwest.airouter.data

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.util.Base64
import cz.darkwest.airouter.report.AppLog
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File
import java.util.UUID

/** Fotky v chatu: zmenšené JPEGy v soukromé složce appky (nikam jinam se neposílají než do API modelu). */
object Images {
    private const val MAX_SIDE = 1600

    fun dir(ctx: Context) = File(ctx.filesDir, "img").apply { mkdirs() }
    fun file(ctx: Context, name: String) = File(dir(ctx), name)
    fun split(images: String?): List<String> = images?.split('\n')?.map { it.trim() }?.filter { it.isNotEmpty() }.orEmpty()

    /** Načte fotku z galerie/fotoaparátu, otočí podle EXIF, zmenší a uloží. Vrací jméno souboru. */
    suspend fun import(ctx: Context, uri: Uri): String? = withContext(Dispatchers.IO) {
        try {
            val cr = ctx.contentResolver
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            cr.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) }
            if (bounds.outWidth <= 0) return@withContext null
            var sample = 1
            while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= MAX_SIDE) sample *= 2
            var bmp = cr.openInputStream(uri)?.use {
                BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = sample })
            } ?: return@withContext null
            val rot = runCatching {
                cr.openInputStream(uri)?.use { ExifInterface(it).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL) }
            }.getOrNull()
            val deg = when (rot) {
                ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                else -> 0f
            }
            val scale = MAX_SIDE.toFloat() / maxOf(bmp.width, bmp.height)
            if (deg != 0f || scale < 1f) {
                val m = Matrix().apply { if (scale < 1f) postScale(scale, scale); if (deg != 0f) postRotate(deg) }
                val r = Bitmap.createBitmap(bmp, 0, 0, bmp.width, bmp.height, m, true)
                if (r !== bmp) bmp.recycle()
                bmp = r
            }
            val name = UUID.randomUUID().toString() + ".jpg"
            file(ctx, name).outputStream().use { bmp.compress(Bitmap.CompressFormat.JPEG, 85, it) }
            AppLog.d("img", "fotka ${bmp.width}×${bmp.height}, ${file(ctx, name).length() / 1024} kB")
            bmp.recycle()
            name
        } catch (e: Throwable) {
            AppLog.d("img", "nejde načíst fotku: ${e.javaClass.simpleName} ${e.message?.take(100)}")
            null
        }
    }

    fun dataUrl(ctx: Context, name: String): String? {
        val f = file(ctx, name)
        if (!f.exists()) return null
        return "data:image/jpeg;base64," + Base64.encodeToString(f.readBytes(), Base64.NO_WRAP)
    }

    /** Smaže fotky, na které už neodkazuje žádná zpráva (po smazání chatu). Čerstvé nechá (rozepsané). */
    fun cleanup(ctx: Context, referenced: Set<String>) {
        val old = System.currentTimeMillis() - 6 * 3600_000L
        dir(ctx).listFiles()?.forEach { if (it.name !in referenced && it.lastModified() < old) it.delete() }
        File(ctx.cacheDir, "camera").listFiles()?.forEach { if (it.lastModified() < old) it.delete() }
    }
}
