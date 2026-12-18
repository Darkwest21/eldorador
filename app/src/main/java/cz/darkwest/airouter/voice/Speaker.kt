package cz.darkwest.airouter.voice

import android.content.Context
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import cz.darkwest.airouter.report.AppLog
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import java.util.Locale

/** Rozdělí Markdown odpověď na věty k přečtení; bloky kódu přeskočí. */
object SpeechText {
    private val codeRx = Regex("```[\\s\\S]*?(```|$)")
    private val headRx = Regex("^\\s*#{1,6}\\s*")
    private val bulletRx = Regex("^\\s*([-*•]|\\d+[.)])\\s+")
    private val linkRx = Regex("\\[(.*?)]\\((.*?)\\)")
    private val symRx = Regex("[*_`>|#]")
    private val sentRx = Regex("(?<=[.!?…])\\s+")

    fun chunks(md: String): List<String> {
        val noCode = codeRx.replace(md, "\n(Tady je blok kódu, ten nečtu.)\n")
        return noCode.lines()
            .map { l -> symRx.replace(linkRx.replace(bulletRx.replace(headRx.replace(l, ""), ""), "$1"), "").trim() }
            .filter { it.isNotBlank() }
            .flatMap { line -> line.split(sentRx).map { it.trim() }.filter { it.isNotBlank() } }
    }
}

/**
 * Čtení nahlas hlasem telefonu (offline, zdarma, bez limitů).
 * Čte po větách, aby šlo zvýrazňovat právě čtenou větu a začít odkudkoli.
 */
class Speaker(private val ctx: Context) {
    private var tts: TextToSpeech? = null
    private var ready = false
    private var pending: (() -> Unit)? = null
    private var chunks: List<String> = emptyList()
    private var tag = ""

    private val _current = MutableStateFlow(-1)
    val current: StateFlow<Int> = _current
    private val _speaking = MutableStateFlow(false)
    val speaking: StateFlow<Boolean> = _speaking
    private val _finished = MutableSharedFlow<String>(extraBufferCapacity = 4)
    /** Vyšle tag, když se dočte celý text (ne při ručním zastavení). */
    val finished: SharedFlow<String> = _finished
    private val _problem = MutableSharedFlow<String>(extraBufferCapacity = 4)
    val problem: SharedFlow<String> = _problem

    var rate: Float = 1f

    private fun ensure(then: () -> Unit) {
        if (ready) { then(); return }
        pending = then
        if (tts != null) return
        tts = TextToSpeech(ctx) { status ->
            if (status != TextToSpeech.SUCCESS) {
                _problem.tryEmit("Hlas telefonu nejde spustit. Zkontroluj Nastavení → Převod textu na řeč.")
                tts = null
                return@TextToSpeech
            }
            val t = tts ?: return@TextToSpeech
            val r = t.setLanguage(Locale("cs", "CZ"))
            if (r == TextToSpeech.LANG_MISSING_DATA || r == TextToSpeech.LANG_NOT_SUPPORTED) {
                _problem.tryEmit("V telefonu chybí český hlas. Nainstaluj ho v Nastavení → Převod textu na řeč (Google).")
            }
            t.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String?) {
                    id?.substringAfterLast(':')?.toIntOrNull()?.let { _current.value = it }
                }
                override fun onDone(id: String?) {
                    val i = id?.substringAfterLast(':')?.toIntOrNull() ?: return
                    if (i >= chunks.lastIndex) {
                        _speaking.value = false
                        _current.value = -1
                        _finished.tryEmit(tag)
                    }
                }
                @Deprecated("Deprecated in Java")
                override fun onError(id: String?) {
                    _speaking.value = false
                    AppLog.d("tts", "chyba čtení")
                }
                override fun onStop(id: String?, interrupted: Boolean) {}
            })
            ready = true
            pending?.invoke()
            pending = null
        }
    }

    fun speak(parts: List<String>, from: Int, tag: String) {
        if (parts.isEmpty()) return
        ensure {
            val t = tts ?: return@ensure
            t.stop()
            chunks = parts
            this.tag = tag
            t.setSpeechRate(rate)
            _speaking.value = true
            _current.value = from.coerceIn(0, parts.lastIndex)
            for (i in from.coerceIn(0, parts.lastIndex)..parts.lastIndex) {
                t.speak(parts[i], TextToSpeech.QUEUE_ADD, Bundle(), "$tag:$i")
            }
            AppLog.d("tts", "čtu ${parts.size - from} vět ($tag)")
        }
    }

    fun stop() {
        tts?.stop()
        _speaking.value = false
    }
}
