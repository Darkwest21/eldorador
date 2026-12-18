package cz.darkwest.airouter.voice

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.PlaybackParams
import android.util.Base64
import cz.darkwest.airouter.core.ProviderId
import cz.darkwest.airouter.data.KeyRepo
import cz.darkwest.airouter.data.SettingsStore
import cz.darkwest.airouter.report.AppLog
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.add
import kotlinx.serialization.json.addJsonObject
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonArray
import kotlinx.serialization.json.putJsonObject
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.io.File
import java.security.MessageDigest
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.concurrent.TimeUnit

/** Hlasové enginy. */
object Tts {
    const val AUTO = "auto"
    const val PHONE = "phone"
    const val GEMINI = "gemini"
    const val AZURE = "azure"
    const val ELEVEN = "eleven"
    const val KEY_AZURE = "TTS_AZURE"
    const val KEY_ELEVEN = "TTS_ELEVEN"

    fun label(e: String) = when (e) {
        GEMINI -> "Gemini AI"
        AZURE -> "Azure Neural"
        ELEVEN -> "ElevenLabs"
        PHONE -> "Telefon"
        else -> "Auto"
    }

    /** Hlasy Gemini (popisy podle dokumentace Google, čeština je v náhledu). */
    val geminiVoices = listOf(
        "Charon" to "muž · hluboký vypravěč",
        "Orus" to "muž · pevný, rozhodný",
        "Iapetus" to "muž · jasný, zřetelný",
        "Sadaltager" to "muž · moudrý, rozvážný",
        "Algenib" to "muž · chraplavý",
        "Rasalgethi" to "muž · věcný moderátor",
        "Gacrux" to "žena · zralá, klidná",
        "Kore" to "žena · pevná",
        "Sulafat" to "žena · vřelá",
    )

    val azureVoices = listOf("cs-CZ-AntoninNeural" to "Antonín · muž", "cs-CZ-VlastaNeural" to "Vlasta · žena")

    /** Styl čtení pro Gemini – obecný styl vypravěče, žádná konkrétní osoba. */
    const val STYLE = "Přečti následující český text jako zkušený profesionální vypravěč audioknih a televizní moderátor: " +
        "hluboký, sametový a klidný hlas, vřelý a důvěryhodný projev, spíše pomalejší tempo, přirozené pauzy mezi větami " +
        "a delší pauzy mezi odstavci, pečlivá spisovná výslovnost, jemná dramatičnost a napětí tam, kde se to hodí. " +
        "Nic nepřidávej ani nevynechávej, přečti jen tento text:"
}

class TtsQuotaException(msg: String) : Exception(msg)

/** Žádost, aby zbytek dočetl hlas telefonu (prémiové hlasy došly). */
data class TtsFallback(val parts: List<SpeechPart>, val from: Int, val tag: String)

/**
 * Prémiové „audioknižní“ hlasy: Gemini TTS, Azure Neural, ElevenLabs.
 * Čte po větších blocích, další blok si připravuje dopředu, audio ukládá do mezipaměti
 * (opakované přečtení nic nestojí) a rychlost mění za chodu bez restartu.
 * Když hlas narazí na limit, plynule přejde na další engine a nakonec na hlas telefonu.
 */
class PremiumTts(
    private val ctx: Context,
    baseHttp: OkHttpClient,
    private val keys: KeyRepo,
    private val settings: SettingsStore,
    private val scope: CoroutineScope,
) {
    private val http = baseHttp.newBuilder().readTimeout(120, TimeUnit.SECONDS).callTimeout(150, TimeUnit.SECONDS).build()
    private val json = Json { ignoreUnknownKeys = true }
    private val dir = File(ctx.cacheDir, "tts").apply { mkdirs() }
    private val am = ctx.getSystemService(AudioManager::class.java)
    private val attrs = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANT)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build()
    private val focusReq = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
        .setAudioAttributes(attrs).setOnAudioFocusChangeListener { if (it == AudioManager.AUDIOFOCUS_LOSS) stop() }.build()

    private val _speaking = MutableStateFlow(false)
    val speaking: StateFlow<Boolean> = _speaking
    private val _paused = MutableStateFlow(false)
    val paused: StateFlow<Boolean> = _paused
    private val _preparing = MutableStateFlow(false)
    val preparing: StateFlow<Boolean> = _preparing
    private val _current = MutableStateFlow(-1)
    val current: StateFlow<Int> = _current
    private val _engine = MutableStateFlow("")
    val engine: StateFlow<String> = _engine
    private val _finished = MutableSharedFlow<String>(extraBufferCapacity = 4)
    val finished: SharedFlow<String> = _finished
    private val _problem = MutableSharedFlow<String>(extraBufferCapacity = 4)
    val problem: SharedFlow<String> = _problem
    private val _fallback = MutableSharedFlow<TtsFallback>(extraBufferCapacity = 2)
    val fallback: SharedFlow<TtsFallback> = _fallback

    /** Okamžitý start: hlas telefonu přečte první větu, než dorazí AI zvuk (nastavuje App). */
    var bridge: (suspend (parts: List<SpeechPart>, from: Int) -> Unit)? = null
    fun bridgeAt(i: Int) { if (i >= 0) _current.value = i }

    private var job: Job? = null
    private var player: MediaPlayer? = null
    private var rate = 1f
    private val exhaustedUntil = HashMap<String, Long>()

    init {
        // mezipaměť starší než 14 dní pryč
        runCatching { dir.listFiles()?.filter { System.currentTimeMillis() - it.lastModified() > 14 * 86_400_000L }?.forEach { it.delete() } }
    }

    /** Pořadí enginů, které jdou teď použít (s klíčem a bez vyčerpaného limitu). */
    suspend fun order(choice: String): List<String> {
        if (choice == Tts.PHONE) return emptyList()
        val st = settings.value
        val have = buildList {
            if (keys.secretByName(Tts.KEY_AZURE) != null && st.azureRegion.isNotBlank()) add(Tts.AZURE)
            if (keys.usable(ProviderId.GEMINI).isNotEmpty()) add(Tts.GEMINI)
            if (keys.secretByName(Tts.KEY_ELEVEN) != null) add(Tts.ELEVEN)
        }
        val now = System.currentTimeMillis()
        val ok = have.filter { (exhaustedUntil[it] ?: 0L) < now }
        return if (choice in ok) listOf(choice) + ok.filter { it != choice } else ok
    }

    // ------------------------------------------------------------ přehrávání

    fun setRate(r: Float) {
        rate = r
        val p = player ?: return
        runCatching { if (p.isPlaying) p.playbackParams = PlaybackParams().setSpeed(r).setPitch(1f) }
    }

    fun pause() {
        runCatching { player?.pause() }
        _paused.value = true
    }

    fun resume() {
        val p = player ?: return
        runCatching { p.start(); p.playbackParams = PlaybackParams().setSpeed(rate).setPitch(1f) }
        _paused.value = false
    }

    fun stop() {
        job?.cancel()
        job = null
    }

    private fun maxChars(engine: String, first: Boolean) = when (engine) {
        Tts.GEMINI -> if (first) 450 else 3200     // Gemini má malou denní kvótu: velké bloky
        Tts.ELEVEN -> if (first) 250 else 1200
        else -> if (first) 160 else 1500           // Azure: první věta hned, zbytek po větších blocích
    }

    private fun chunk(parts: List<SpeechPart>, start: Int, engine: String, first: Boolean): Int {
        val max = maxChars(engine, first)
        var n = 0
        var len = 0
        while (start + n <= parts.lastIndex) {
            val l = parts[start + n].text.length + 1
            if (n > 0 && len + l > max) break
            len += l
            n++
        }
        return n.coerceAtLeast(1)
    }

    fun play(parts: List<SpeechPart>, from: Int, tag: String, order: List<String>, startRate: Float) {
        stop()
        rate = startRate
        val engines = order.toMutableList()
        job = scope.launch(Dispatchers.Main) {
            _speaking.value = true
            _paused.value = false
            _current.value = from
            runCatching { am?.requestAudioFocus(focusReq) }
            var completed = false
            try {
                var i = from.coerceIn(0, parts.lastIndex)
                var first = true
                var pre: Triple<Int, String, Deferred<File?>>? = null
                // Okamžitý start: pomalejší AI hlas (Gemini/ElevenLabs) se chystá, mezitím čte telefon
                val e0 = engines.firstOrNull()
                val br = bridge
                if (br != null && settings.value.instantVoice && (e0 == Tts.GEMINI || e0 == Tts.ELEVEN)) {
                    var b = 0; var len = 0
                    while (i + b < parts.lastIndex && b < 3 && len < 110) { len += parts[i + b].text.length; b++ }
                    val firstN = chunk(parts, i, e0, true)
                    if (b > 0 && !cached(e0, parts.subList(i, i + firstN))) {
                        val at = i + b
                        val nn = chunk(parts, at, e0, true)
                        pre = Triple(at, e0, scope.async(Dispatchers.IO) { runCatching { synth(e0, parts.subList(at, at + nn)) }.getOrNull() })
                        AppLog.d("tts", "okamžitý start: $b vět telefonem, $e0 od věty $at")
                        br(parts.subList(0, at), i)
                        i = at
                    }
                }
                while (i <= parts.lastIndex) {
                    val engine = engines.firstOrNull()
                    if (engine == null) {
                        _fallback.tryEmit(TtsFallback(parts, i, tag))
                        return@launch
                    }
                    _engine.value = engine
                    val n = chunk(parts, i, engine, first)
                    val block = parts.subList(i, i + n)
                    val file: File? = try {
                        _preparing.value = true
                        val p = pre
                        (if (p != null && p.first == i && p.second == engine) p.third.await() else null)
                            ?: withContext(Dispatchers.IO) { synth(engine, block) }
                    } catch (e: TtsQuotaException) {
                        exhaustedUntil[engine] = quotaReset(engine)
                        _problem.tryEmit("${Tts.label(engine)}: ${e.message}. Přepínám hlas.")
                        AppLog.d("tts", "$engine limit: ${e.message}")
                        engines.removeAt(0); pre = null
                        continue
                    } catch (e: kotlinx.coroutines.CancellationException) {
                        throw e
                    } catch (e: Exception) {
                        AppLog.d("tts", "$engine chyba: ${e.javaClass.simpleName} ${e.message?.take(160)}")
                        _problem.tryEmit("${Tts.label(engine)} teď nejde (${e.message?.take(60)}). Přepínám hlas.")
                        exhaustedUntil[engine] = System.currentTimeMillis() + 10 * 60_000L
                        engines.removeAt(0); pre = null
                        continue
                    } finally {
                        _preparing.value = false
                    }
                    if (file == null) { engines.removeAt(0); continue }
                    // další blok si připrav dopředu, ať nejsou mezery
                    val next = i + n
                    pre = if (next <= parts.lastIndex) {
                        val nn = chunk(parts, next, engine, false)
                        Triple(next, engine, scope.async(Dispatchers.IO) { runCatching { synth(engine, parts.subList(next, next + nn)) }.getOrNull() })
                    } else null
                    playFile(file, parts, i, n)
                    i = next
                    first = false
                }
                completed = true
            } finally {
                runCatching { player?.release() }
                player = null
                _speaking.value = false
                _paused.value = false
                _preparing.value = false
                _current.value = -1
                runCatching { am?.abandonAudioFocusRequest(focusReq) }
                if (completed) _finished.tryEmit(tag)
            }
        }
    }

    private suspend fun playFile(file: File, parts: List<SpeechPart>, start: Int, count: Int) {
        val done = CompletableDeferred<Unit>()
        val mp = MediaPlayer()
        player = mp
        mp.setAudioAttributes(attrs)
        mp.setDataSource(file.path)
        mp.setOnCompletionListener { done.complete(Unit) }
        mp.setOnErrorListener { _, _, _ -> done.complete(Unit); true }
        mp.prepare()
        mp.start()
        runCatching { mp.playbackParams = PlaybackParams().setSpeed(rate).setPitch(1f) }
        // odhad čtené věty podle poměru znaků
        val w = parts.subList(start, start + count).map { it.text.length + 8 }
        val total = w.sum().toFloat()
        val cum = w.runningFold(0) { a, b -> a + b }.drop(1)
        try {
            while (!done.isCompleted) {
                val d = runCatching { mp.duration }.getOrDefault(0)
                val p = runCatching { mp.currentPosition }.getOrDefault(0)
                if (d > 0) {
                    val f = p.toFloat() / d * total
                    val k = cum.indexOfFirst { it >= f }.let { if (it < 0) count - 1 else it }
                    _current.value = start + k
                }
                delay(150)
            }
        } finally {
            runCatching { mp.release() }
            if (player === mp) player = null
        }
    }

    private fun quotaReset(engine: String): Long = when (engine) {
        Tts.GEMINI -> {
            val z = ZoneId.of("America/Los_Angeles")
            ZonedDateTime.now(z).toLocalDate().plusDays(1).atStartOfDay(z).toInstant().toEpochMilli()
        }
        Tts.ELEVEN -> System.currentTimeMillis() + 6 * 3600_000L
        else -> System.currentTimeMillis() + 3600_000L
    }

    // ------------------------------------------------------------ syntéza

    private fun sha(s: String) = MessageDigest.getInstance("SHA-1").digest(s.toByteArray()).joinToString("") { "%02x".format(it) }

    private fun cacheFile(engine: String, block: List<SpeechPart>): File {
        val st = settings.value
        val voice = when (engine) {
            Tts.GEMINI -> st.geminiVoice
            Tts.AZURE -> st.azureVoice
            else -> st.elevenVoice
        }
        val text = block.joinToString(" ") { it.text }
        return File(dir, sha("$engine|$voice|$text") + if (engine == Tts.GEMINI) ".wav" else ".mp3")
    }

    private fun cached(engine: String, block: List<SpeechPart>) = cacheFile(engine, block).let { it.exists() && it.length() > 1000 }

    private suspend fun synth(engine: String, block: List<SpeechPart>): File {
        val st = settings.value
        val voice = when (engine) {
            Tts.GEMINI -> st.geminiVoice
            Tts.AZURE -> st.azureVoice
            else -> st.elevenVoice
        }
        val text = block.joinToString(" ") { it.text }
        val f = cacheFile(engine, block)
        if (f.exists() && f.length() > 1000) return f.also { it.setLastModified(System.currentTimeMillis()) }
        val t0 = System.currentTimeMillis()
        val bytes = when (engine) {
            Tts.GEMINI -> gemini(block, voice)
            Tts.AZURE -> azure(block, voice)
            Tts.ELEVEN -> eleven(text)
            else -> error("neznámý hlas")
        }
        f.writeBytes(bytes)
        AppLog.d("tts", "$engine ${text.length} znaků za ${System.currentTimeMillis() - t0} ms")
        return f
    }

    private fun post(req: Request): ByteArray = http.newCall(req).execute().use { res ->
        val b = res.body?.bytes() ?: ByteArray(0)
        if (!res.isSuccessful) {
            val msg = String(b).take(300)
            when (res.code) {
                429 -> throw TtsQuotaException("vyčerpaný limit zdarma")
                401, 402, 403 -> if (msg.contains("quota", true) || msg.contains("limit", true) || res.code == 402)
                    throw TtsQuotaException("vyčerpaný limit zdarma") else throw Exception("klíč nefunguje (${res.code})")
                else -> throw Exception("chyba ${res.code}: ${msg.take(80)}")
            }
        }
        b
    }

    // ---- Gemini TTS (používá stávající Gemini klíč)

    private suspend fun geminiModel(key: String, refresh: Boolean = false): String {
        val cached = settings.value.geminiTtsModel
        if (cached.isNotBlank() && !refresh) return cached
        val txt = http.newCall(Request.Builder().url("https://generativelanguage.googleapis.com/v1beta/models?pageSize=300")
            .header("x-goog-api-key", key).build()).execute().use { it.body?.string().orEmpty() }
        val names = runCatching {
            (json.parseToJsonElement(txt).jsonObject["models"] as? JsonArray).orEmpty()
                .mapNotNull { ((it as? JsonObject)?.get("name") as? JsonPrimitive)?.contentOrNull?.removePrefix("models/") }
        }.getOrDefault(emptyList()).filter { "tts" in it }
        fun ver(n: String) = Regex("""(\d+(?:\.\d+)?)""").find(n)?.value?.toDoubleOrNull() ?: 0.0
        val best = names.sortedWith(
            compareByDescending<String> { "flash" in it && "lite" !in it }.thenByDescending { ver(it) }.thenBy { "preview" in it }
        ).firstOrNull() ?: "gemini-2.5-flash-preview-tts"
        settings.update { it.copy(geminiTtsModel = best) }
        AppLog.d("tts", "Gemini TTS model: $best")
        return best
    }

    private suspend fun gemini(block: List<SpeechPart>, voice: String): ByteArray {
        val key = keys.usable(ProviderId.GEMINI).firstOrNull()?.second ?: throw Exception("chybí Gemini klíč")
        val text = buildString {
            block.forEach { p ->
                append(p.text)
                append(if (p.pauseAfter >= 400 || p.heading) "\n\n" else " ")
            }
        }.trim()
        fun body(withLang: Boolean) = buildJsonObject {
            putJsonArray("contents") { addJsonObject { putJsonArray("parts") { addJsonObject { put("text", Tts.STYLE + "\n\n" + text) } } } }
            putJsonObject("generationConfig") {
                putJsonArray("responseModalities") { add("AUDIO") }
                putJsonObject("speechConfig") {
                    if (withLang) put("languageCode", "cs-CZ")
                    putJsonObject("voiceConfig") { putJsonObject("prebuiltVoiceConfig") { put("voiceName", voice) } }
                }
            }
        }.toString()
        var model = geminiModel(key)
        var withLang = true
        repeat(3) { attempt ->
            val req = Request.Builder().url("https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent")
                .header("x-goog-api-key", key)
                .post(body(withLang).toRequestBody("application/json".toMediaType())).build()
            val res = http.newCall(req).execute()
            val txt = res.use { it.body?.string().orEmpty() }
            when {
                res.code == 429 -> throw TtsQuotaException("dnešní limit Gemini hlasu je vyčerpaný")
                res.code == 404 && attempt == 0 -> { model = geminiModel(key, refresh = true); return@repeat }
                res.code == 400 && withLang -> { withLang = false; return@repeat }
                !res.isSuccessful -> throw Exception("chyba ${res.code}")
            }
            val parts = json.parseToJsonElement(txt).jsonObject["candidates"]?.let { (it as JsonArray).firstOrNull() as? JsonObject }
                ?.get("content")?.let { (it as JsonObject)["parts"] as? JsonArray }.orEmpty()
            var mime = ""
            val pcm = java.io.ByteArrayOutputStream()
            parts.forEach { p ->
                val inline = (p as? JsonObject)?.get("inlineData") as? JsonObject ?: return@forEach
                mime = (inline["mimeType"] as? JsonPrimitive)?.contentOrNull ?: mime
                val data = (inline["data"] as? JsonPrimitive)?.contentOrNull ?: return@forEach
                pcm.write(Base64.decode(data, Base64.DEFAULT))
            }
            if (pcm.size() == 0) throw Exception("prázdné audio")
            val sr = Regex("""rate=(\d+)""").find(mime)?.groupValues?.get(1)?.toIntOrNull() ?: 24000
            return wav(pcm.toByteArray(), sr)
        }
        throw Exception("Gemini hlas nejde")
    }

    private fun wav(pcm: ByteArray, sampleRate: Int): ByteArray {
        val ch = 1; val bits = 16
        val byteRate = sampleRate * ch * bits / 8
        val out = java.io.ByteArrayOutputStream(44 + pcm.size)
        fun i32(v: Int) = out.write(byteArrayOf(v.toByte(), (v shr 8).toByte(), (v shr 16).toByte(), (v shr 24).toByte()))
        fun i16(v: Int) = out.write(byteArrayOf(v.toByte(), (v shr 8).toByte()))
        out.write("RIFF".toByteArray()); i32(36 + pcm.size); out.write("WAVE".toByteArray())
        out.write("fmt ".toByteArray()); i32(16); i16(1); i16(ch); i32(sampleRate); i32(byteRate); i16(ch * bits / 8); i16(bits)
        out.write("data".toByteArray()); i32(pcm.size); out.write(pcm)
        return out.toByteArray()
    }

    // ---- Azure Neural (Antonín / Vlasta), F0 zdarma 0,5 mil. znaků měsíčně

    private fun esc(s: String) = s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&apos;")

    private suspend fun azure(block: List<SpeechPart>, voice: String): ByteArray {
        val key = keys.secretByName(Tts.KEY_AZURE) ?: throw Exception("chybí Azure klíč")
        val region = settings.value.azureRegion.trim().lowercase().replace(" ", "")
        val ssml = buildString {
            append("<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='cs-CZ'>")
            append("<voice name='${esc(voice)}'><prosody rate='-6%'>")
            block.forEach { p ->
                append(esc(p.text))
                if (p.pauseAfter > 0) append("<break time='${p.pauseAfter + 150}ms'/>") else append(" ")
            }
            append("</prosody></voice></speak>")
        }
        val req = Request.Builder().url("https://$region.tts.speech.microsoft.com/cognitiveservices/v1")
            .header("Ocp-Apim-Subscription-Key", key)
            .header("X-Microsoft-OutputFormat", "audio-24khz-96kbitrate-mono-mp3")
            .header("User-Agent", "Eldorador")
            .post(ssml.toRequestBody("application/ssml+xml".toMediaType())).build()
        return post(req)
    }

    // ---- ElevenLabs (zdarma asi 10 minut měsíčně, nejpřirozenější)

    private suspend fun elevenVoice(key: String): String {
        val cur = settings.value.elevenVoice
        if (cur.isNotBlank()) return cur
        val txt = http.newCall(Request.Builder().url("https://api.elevenlabs.io/v1/voices").header("xi-api-key", key).build())
            .execute().use { it.body?.string().orEmpty() }
        val voices = runCatching { (json.parseToJsonElement(txt).jsonObject["voices"] as JsonArray).map { it as JsonObject } }.getOrDefault(emptyList())
        fun nm(o: JsonObject) = (o["name"] as? JsonPrimitive)?.contentOrNull.orEmpty()
        val pick = listOf("George", "Daniel", "Brian", "Adam", "Bill").firstNotNullOfOrNull { want -> voices.firstOrNull { nm(it).startsWith(want) } }
            ?: voices.firstOrNull() ?: throw Exception("žádný hlas v účtu")
        val id = (pick["voice_id"] as? JsonPrimitive)?.contentOrNull ?: throw Exception("hlas bez ID")
        settings.update { it.copy(elevenVoice = id) }
        return id
    }

    private suspend fun eleven(text: String): ByteArray {
        val key = keys.secretByName(Tts.KEY_ELEVEN) ?: throw Exception("chybí ElevenLabs klíč")
        val voice = elevenVoice(key)
        val body = buildJsonObject {
            put("text", text)
            put("model_id", "eleven_multilingual_v2")
            putJsonObject("voice_settings") { put("stability", 0.55); put("similarity_boost", 0.8); put("style", 0.15) }
        }.toString()
        val req = Request.Builder().url("https://api.elevenlabs.io/v1/text-to-speech/$voice?output_format=mp3_44100_128")
            .header("xi-api-key", key).header("Accept", "audio/mpeg")
            .post(body.toRequestBody("application/json".toMediaType())).build()
        return post(req)
    }
}

private fun JsonArray?.orEmpty(): List<kotlinx.serialization.json.JsonElement> = this ?: emptyList()
