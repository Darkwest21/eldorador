package cz.darkwest.airouter.report

import android.content.Context
import android.os.Build
import android.util.Log
import cz.darkwest.airouter.BuildConfig
import cz.darkwest.airouter.net.ChatClient
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Kruhový log posledních kroků v appce (bez klíčů) + zachycení pádu do souboru. */
object AppLog {
    private const val MAX = 300
    private val buf = ArrayDeque<String>()
    private var crashFile: File? = null
    private val fmt = SimpleDateFormat("HH:mm:ss", Locale.US)

    private val keyRx = Regex("""(sk-or-v1-|sk-|gsk_|csk-|nvapi-|AIza)[A-Za-z0-9_\-]{8,}""")
    private val bearerRx = Regex("""Bearer\s+\S+""")

    fun init(ctx: Context) {
        crashFile = File(ctx.filesDir, "last_crash.txt")
        val prev = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { t, e ->
            runCatching {
                crashFile?.writeText(
                    SimpleDateFormat("d.M.yyyy HH:mm:ss", Locale.US).format(Date()) + " verze " +
                        BuildConfig.VERSION_NAME + "\n" + redact(Log.getStackTraceString(e)).take(8000)
                )
            }
            prev?.uncaughtException(t, e)
        }
        d("app", "start ${BuildConfig.VERSION_NAME}")
    }

    fun redact(s: String): String = bearerRx.replace(keyRx.replace(s, "[KLÍČ]"), "Bearer [KLÍČ]")

    @Synchronized
    fun d(tag: String, msg: String) {
        buf.addLast("${fmt.format(Date())} $tag: ${redact(msg)}")
        while (buf.size > MAX) buf.removeFirst()
    }

    fun e(tag: String, t: Throwable) = d(tag, "CHYBA ${t.javaClass.simpleName}: ${t.message}")

    @Synchronized
    fun lines(): List<String> = buf.toList()

    fun lastCrash(): String? = crashFile?.takeIf { it.exists() }?.readText()
    fun clearCrash() { crashFile?.delete() }
}

/** Hlášení chyb: text se dá zkopírovat, nebo poslat vývojáři přes ntfy (bez jména, e-mailu i klíčů). */
class BugReporter(private val client: ChatClient) {

    fun text(note: String, summary: List<String>): String {
        val crash = AppLog.lastCrash()
        val lines = AppLog.lines().takeLast(120)
        return buildList {
            add("Eldorador – hlášení")
            add("Verze: ${BuildConfig.VERSION_NAME} (${BuildConfig.VERSION_CODE})")
            add("Zařízení: ${Build.MANUFACTURER} ${Build.MODEL}, Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})")
            addAll(summary)
            if (note.isNotBlank()) { add(""); add("Poznámka: $note") }
            if (crash != null) { add(""); add("Poslední pád:"); add(crash) }
            add("")
            add("Posledních ${lines.size} kroků:")
            addAll(lines)
        }.joinToString("\n").let(AppLog::redact)
    }

    suspend fun send(text: String) {
        val body = if (text.length > 3900) text.take(3900) + "\n…zkráceno" else text
        client.postText(
            "https://ntfy.sh/${BuildConfig.DEV_TOPIC}", body,
            mapOf("Title" to "Eldorador ${BuildConfig.VERSION_NAME}", "Tags" to "bug"),
        )
    }
}
