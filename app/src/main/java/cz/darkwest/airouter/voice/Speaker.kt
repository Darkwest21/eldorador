package cz.darkwest.airouter.voice

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import cz.darkwest.airouter.report.AppLog
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import java.util.Locale

/** Jedna čtená část + pauza po ní (ms), aby čtení mělo přirozený rytmus. */
data class SpeechPart(val text: String, val pauseAfter: Int = 0, val heading: Boolean = false)

/** Převod Markdown odpovědi na text, který český hlas přečte přirozeně. */
object SpeechText {
    private val codeRx = Regex("```[\\s\\S]*?(```|$)")
    private val headRx = Regex("^\\s*#{1,6}\\s+")
    private val bulletRx = Regex("^\\s*([-*•+]|\\d+[.)])\\s+")
    private val linkRx = Regex("\\[(.*?)]\\((.*?)\\)")
    private val urlRx = Regex("https?://\\S+")
    private val emojiRx = Regex("[\\x{1F000}-\\x{1FAFF}\\x{2600}-\\x{27BF}\\x{2B00}-\\x{2BFF}\\x{FE0F}]")
    private val symRx = Regex("[*_`>|#]")
    private val tableRuleRx = Regex("^\\s*\\|?\\s*:?-{2,}.*$")
    // věta končí . ! ? … a další začíná velkým písmenem, číslem nebo uvozovkou
    private val sentRx = Regex("(?<=[.!?…])\\s+(?=[\\p{Lu}\\d„\"(])")

    private val abbr = listOf(
        "např." to "například", "tzn." to "to znamená", "tj." to "to jest", "atd." to "a tak dále",
        "apod." to "a podobně", "resp." to "respektive", "popř." to "popřípadě", "tzv." to "takzvaný",
        "mj." to "mimo jiné", "př." to "příklad", "cca" to "zhruba", "vs." to "versus", "aj." to "a jiné",
        "max." to "maximálně", "č." to "číslo", "ks" to "kusů", "Kč" to "korun",
    ).map { (a, b) -> Regex("(?<![\\p{L}])" + Regex.escape(a) + "(?![\\p{L}])", RegexOption.IGNORE_CASE) to b }

    private val symbols = listOf(
        "->" to ", ", "→" to ", ", "←" to ", ", "=>" to ", ", "&" to " a ", "×" to " krát ", "≈" to " přibližně ",
        "~" to " přibližně ", "°C" to " stupňů", "°" to " stupňů", "/" to " lomeno ", "+" to " plus ",
    )

    private fun clean(line: String): String {
        var t = line
        t = linkRx.replace(t, "$1")
        t = urlRx.replace(t, "odkaz")
        t = emojiRx.replace(t, "")
        abbr.forEach { (rx, full) -> t = rx.replace(t, full) }
        t = Regex("(\\d)\\s*%").replace(t, "$1 procent")
        t = t.replace("%", " procent")
        // „/“ jen mezi čísly (1/2), jinak by četl „lomeno“ i v km/h
        t = Regex("(\\d)\\s*/\\s*(\\d)").replace(t, "$1 lomeno $2")
        symbols.filter { it.first != "/" && it.first != "+" }.forEach { (a, b) -> t = t.replace(a, b) }
        t = Regex("(\\d)\\s*\\+\\s*(\\d)").replace(t, "$1 plus $2")
        t = symRx.replace(t, "")
        return t.replace(Regex("\\s{2,}"), " ").trim()
    }

    /** Dlouhé souvětí rozdělí u čárky, ať se dá dobře zvýrazňovat a přeskakovat. */
    private fun splitLong(s: String): List<String> {
        if (s.length <= 240) return listOf(s)
        val mid = s.length / 2
        val cut = (s.indexOf(", ", mid).takeIf { it in 0..(s.length - 20) } ?: s.lastIndexOf(", ", mid).takeIf { it > 20 })
            ?: return listOf(s)
        return splitLong(s.substring(0, cut + 1).trim()) + splitLong(s.substring(cut + 1).trim())
    }

    fun parts(md: String): List<SpeechPart> {
        // seznam webových zdrojů a čísla citací [1] se nečtou
        val body = md.substringBefore("\n---\n🌐").replace(Regex("""\s?\[\d+(?:[,–-]\s?\d+)*]"""), "")
        val noCode = codeRx.replace(body, "\n(Tady je ukázka kódu, tu přeskočím.)\n")
        val out = mutableListOf<SpeechPart>()
        val lines = noCode.lines()
        for ((i, raw) in lines.withIndex()) {
            if (raw.isBlank() || tableRuleRx.matches(raw)) continue
            val isHead = headRx.containsMatchIn(raw)
            val isBullet = bulletRx.containsMatchIn(raw)
            val txt = clean(bulletRx.replace(headRx.replace(raw, ""), ""))
            if (txt.isBlank()) continue
            val endOfPara = i == lines.lastIndex || lines[i + 1].isBlank()
            val sentences = txt.split(sentRx).map { it.trim() }.filter { it.isNotBlank() }.flatMap { splitLong(it) }
            sentences.forEachIndexed { j, sn ->
                val last = j == sentences.lastIndex
                val pause = when {
                    isHead -> 550
                    last && isBullet -> 250
                    last && endOfPara -> 400
                    else -> 0
                }
                out += SpeechPart(sn, pause, isHead)
            }
        }
        return out
    }

    fun simple(text: String) = listOf(SpeechPart(text))
}

data class VoiceInfo(val name: String, val label: String, val network: Boolean)

/**
 * Čtení nahlas hlasem telefonu (offline i online hlasy Google, zdarma, bez limitů).
 * Čte po větách s přirozenými pauzami, zvýrazňuje větu i právě čtené slovo,
 * ztlumí hudbu (audio focus) a umí vybrat nejkvalitnější český hlas.
 */
class Speaker(private val ctx: Context) {
    private var tts: TextToSpeech? = null
    private var ready = false
    private var pending: (() -> Unit)? = null
    private var parts: List<SpeechPart> = emptyList()
    private var tag = ""
    private val am = ctx.getSystemService(AudioManager::class.java)
    private val attrs = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ASSISTANT)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()
    private val focusReq = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
        .setAudioAttributes(attrs)
        .setOnAudioFocusChangeListener { ch -> if (ch == AudioManager.AUDIOFOCUS_LOSS) stop() }
        .build()

    private val _current = MutableStateFlow(-1)
    val current: StateFlow<Int> = _current
    /** Rozsah právě čteného slova v aktuální větě (start, end). */
    private val _word = MutableStateFlow<Pair<Int, Int>?>(null)
    val word: StateFlow<Pair<Int, Int>?> = _word
    private val _speaking = MutableStateFlow(false)
    val speaking: StateFlow<Boolean> = _speaking
    private val _voices = MutableStateFlow<List<VoiceInfo>>(emptyList())
    val voices: StateFlow<List<VoiceInfo>> = _voices
    private val _activeVoice = MutableStateFlow("")
    val activeVoice: StateFlow<String> = _activeVoice
    private val _finished = MutableSharedFlow<String>(extraBufferCapacity = 4)
    /** Vyšle tag, když se dočte celý text (ne při ručním zastavení). */
    val finished: SharedFlow<String> = _finished
    private val _problem = MutableSharedFlow<String>(extraBufferCapacity = 4)
    val problem: SharedFlow<String> = _problem

    var rate = 1f
    var pitch = 1f
    var preferredVoice = ""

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
            t.setAudioAttributes(attrs)
            loadVoices(t)
            t.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String?) {
                    val i = id?.substringAfterLast(':')?.toIntOrNull() ?: return
                    _current.value = i
                    _word.value = null
                }

                override fun onRangeStart(id: String?, start: Int, end: Int, frame: Int) {
                    val i = id?.substringAfterLast(':')?.toIntOrNull() ?: return
                    if (i == _current.value) _word.value = start to end
                }

                override fun onDone(id: String?) {
                    val i = id?.substringAfterLast(':')?.toIntOrNull() ?: return
                    if (i >= parts.lastIndex) finishAll(true)
                }

                @Deprecated("Deprecated in Java")
                override fun onError(id: String?) {
                    AppLog.d("tts", "chyba čtení")
                    finishAll(false)
                }

                override fun onStop(id: String?, interrupted: Boolean) {}
            })
            ready = true
            pending?.invoke()
            pending = null
        }
    }

    private fun finishAll(completed: Boolean) {
        _speaking.value = false
        _word.value = null
        if (completed) { _current.value = -1; _finished.tryEmit(tag) }
        runCatching { am?.abandonAudioFocusRequest(focusReq) }
    }

    private fun loadVoices(t: TextToSpeech) {
        val cz = runCatching { t.voices }.getOrNull().orEmpty()
            .filter { it.locale.language == "cs" && !it.features.contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED) }
            .sortedWith(compareByDescending<Voice> { it.quality }.thenBy { it.isNetworkConnectionRequired })
        _voices.value = cz.mapIndexed { i, v ->
            val q = when {
                v.quality >= Voice.QUALITY_VERY_HIGH -> "nejvyšší"
                v.quality >= Voice.QUALITY_HIGH -> "vysoká"
                else -> "běžná"
            }
            VoiceInfo(v.name, "Hlas ${i + 1} · $q${if (v.isNetworkConnectionRequired) " · online" else " · offline"}", v.isNetworkConnectionRequired)
        }
    }

    private fun applyVoice(t: TextToSpeech) {
        val all = runCatching { t.voices }.getOrNull().orEmpty().filter { it.locale.language == "cs" }
        val chosen = all.firstOrNull { it.name == preferredVoice }
            ?: all.filter { !it.isNetworkConnectionRequired && !it.features.contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED) }
                .maxByOrNull { it.quality }
            ?: all.maxByOrNull { it.quality }
        if (chosen != null && runCatching { t.setVoice(chosen) }.getOrDefault(TextToSpeech.ERROR) == TextToSpeech.SUCCESS) {
            _activeVoice.value = chosen.name
        }
    }

    fun speak(list: List<SpeechPart>, from: Int, tag: String) {
        if (list.isEmpty()) return
        ensure {
            val t = tts ?: return@ensure
            t.stop()
            parts = list
            this.tag = tag
            applyVoice(t)
            t.setSpeechRate(rate)
            t.setPitch(pitch)
            runCatching { am?.requestAudioFocus(focusReq) }
            val start = from.coerceIn(0, list.lastIndex)
            _speaking.value = true
            _current.value = start
            _word.value = null
            for (i in start..list.lastIndex) {
                t.speak(list[i].text, TextToSpeech.QUEUE_ADD, Bundle(), "$tag:$i")
                if (list[i].pauseAfter > 0 && i < list.lastIndex) {
                    t.playSilentUtterance(list[i].pauseAfter.toLong(), TextToSpeech.QUEUE_ADD, "$tag:p$i")
                }
            }
            AppLog.d("tts", "čtu ${list.size - start} vět ($tag), hlas ${_activeVoice.value}")
        }
    }

    /** Krátká ukázka hlasu při výběru. */
    fun preview(voiceName: String) {
        preferredVoice = voiceName
        speak(SpeechText.simple("Ahoj, takhle zním. Tento hlas ti bude číst odpovědi."), 0, "preview")
    }

    fun stop() {
        tts?.stop()
        finishAll(false)
    }

    /** Změna rychlosti/výšky za chodu: pokračuj přesně od věty, která se právě čte. */
    fun restartFromCurrent() {
        if (!_speaking.value || parts.isEmpty()) return
        speak(parts, _current.value.coerceAtLeast(0), tag)
    }

    fun refreshVoices() = ensure { tts?.let { loadVoices(it) } }
}
