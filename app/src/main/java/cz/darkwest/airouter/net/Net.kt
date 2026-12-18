package cz.darkwest.airouter.net

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import kotlinx.coroutines.delay
import java.io.IOException
import java.net.SocketTimeoutException

class FirstTokenTimeout(sec: Int) : Exception("model neodpověděl do $sec s")

object Net {
    fun online(ctx: Context): Boolean = try {
        val cm = ctx.getSystemService(ConnectivityManager::class.java)
        val caps = cm?.getNetworkCapabilities(cm.activeNetwork)
        caps != null && caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    } catch (e: Exception) { true }

    /** Počká, až bude síť (třeba po přepnutí Wi-Fi ↔ mobilní data). */
    suspend fun waitOnline(ctx: Context, maxMs: Long): Boolean {
        val end = System.currentTimeMillis() + maxMs
        delay(700)
        while (System.currentTimeMillis() < end) {
            if (online(ctx)) { delay(400); return true }
            delay(500)
        }
        return online(ctx)
    }

    /** Výpadek spojení (ne timeout serveru ani chyba API). */
    fun isNetworkDrop(e: Throwable) = e is IOException && e !is SocketTimeoutException
}
