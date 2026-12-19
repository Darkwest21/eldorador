package cz.darkwest.airouter.ui

import android.app.Application
import android.content.Context
import android.net.Uri
import android.util.Base64
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import cz.darkwest.airouter.App
import cz.darkwest.airouter.BuildConfig
import cz.darkwest.airouter.core.Category
import cz.darkwest.airouter.core.Mode
import cz.darkwest.airouter.core.ProviderId
import cz.darkwest.airouter.data.AppSettings
import cz.darkwest.airouter.data.ChainEntity
import cz.darkwest.airouter.data.ConversationEntity
import cz.darkwest.airouter.data.MessageEntity
import cz.darkwest.airouter.data.ModelEntity
import cz.darkwest.airouter.report.AppLog
import cz.darkwest.airouter.router.ProviderUsage
import cz.darkwest.airouter.router.describe
import cz.darkwest.airouter.update.GhRelease
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.drop
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import java.security.MessageDigest
import java.security.SecureRandom

enum class Screen(val title: String) {
    CHAT("Chat"), ROUTER("Router"), LIMITS("Limity"), SETTINGS("Nastavení"), KEYS("API klíče"),
    MODELS("Katalog modelů"), HISTORY("Chaty"), REPORT("Nahlásit chybu"), CHANGELOG("Co je nového");

    val isTab get() = this == CHAT || this == ROUTER || this == LIMITS
}

@OptIn(ExperimentalCoroutinesApi::class)
class AppViewModel(app: Application) : AndroidViewModel(app) {
    val c = (app as App).c
    private fun <T> kotlinx.coroutines.flow.Flow<T>.state(init: T): StateFlow<T> =
        stateIn(viewModelScope, SharingStarted.Eagerly, init)

    val screen = MutableStateFlow(Screen.CHAT)
    val settings: StateFlow<AppSettings> = c.settings.flow
    val conversations = c.db.conversationDao().all().state(emptyList<ConversationEntity>())
    val currentConv = MutableStateFlow(c.settings.value.lastConv)
    val messages: StateFlow<List<MessageEntity>> = currentConv
        .flatMapLatest { id -> if (id == 0L) flowOf(emptyList()) else c.db.messageDao().flow(id) }
        .state(emptyList())
    val usage = c.guard.usage.state(emptyList<ProviderUsage>())
    val cooldowns = c.guard.cooldowns
    val keys = c.keys.all.state(emptyList())
    val models = c.catalog.modelsFlow.state(emptyList<ModelEntity>())
    val chains = c.catalog.chainsFlow.state(emptyList<ChainEntity>())
    val running = c.engine.running
    val active = c.engine.active
    val update = c.updater.available
    val releases = MutableStateFlow<List<GhRelease>?>(null)
    val busy = MutableStateFlow<String?>(null)
    val orQuota = MutableStateFlow<Pair<Int, Int>?>(null)

    private val _toast = MutableSharedFlow<String>(extraBufferCapacity = 8)
    val toast: SharedFlow<String> = _toast
    fun toast(s: String) { _toast.tryEmit(s) }

    fun go(s: Screen) { screen.value = s; AppLog.d("ui", "obrazovka ${s.name}") }
    fun back(): Boolean = when {
        screen.value == Screen.KEYS || screen.value == Screen.MODELS || screen.value == Screen.REPORT || screen.value == Screen.CHANGELOG -> { go(Screen.SETTINGS); true }
        screen.value != Screen.CHAT -> { go(Screen.CHAT); true }
        else -> false
    }

    fun updateSettings(f: (AppSettings) -> AppSettings) = c.settings.update(f)

    // ------------------------------------------------------------ chat

    /** Přiložené fotky čekající na odeslání (jména souborů). */
    val pendingImages = MutableStateFlow<List<String>>(emptyList())
    val importing = MutableStateFlow(0)

    fun attach(uri: android.net.Uri, deleteAfter: java.io.File? = null) = viewModelScope.launch {
        if (pendingImages.value.size >= 4) { toast("Najednou max 4 fotky"); return@launch }
        importing.value++
        val name = cz.darkwest.airouter.data.Images.import(c.appContext, uri)
        importing.value--
        deleteAfter?.delete()
        if (name == null) toast("Fotku se nepodařilo načíst") else pendingImages.value = pendingImages.value + name
    }

    fun removePending(name: String) {
        pendingImages.value = pendingImages.value - name
        cz.darkwest.airouter.data.Images.file(c.appContext, name).delete()
    }

    fun send(text: String) {
        val imgs = pendingImages.value
        val t = text.trim().ifEmpty { if (imgs.isNotEmpty()) "Co je na fotce? Popiš to stručně." else "" }
        if (t.isEmpty()) return
        pendingImages.value = emptyList()
        viewModelScope.launch {
            var id = currentConv.value
            if (id == 0L || c.db.conversationDao().get(id) == null) {
                id = c.engine.newConversation(if (imgs.isNotEmpty()) "📷 $t" else t)
                selectConv(id)
            }
            c.engine.send(id, t, imgs)
        }
    }

    fun stop() = c.engine.stop(currentConv.value)
    fun retry(id: Long) = c.engine.retry(id)
    fun continueOther(id: Long) = c.engine.continueWithOther(id)
    fun choose(id: Long) = c.engine.choose(id)

    fun selectConv(id: Long) {
        currentConv.value = id
        c.settings.update { it.copy(lastConv = id) }
    }

    fun newChat() { selectConv(0); go(Screen.CHAT) }

    fun deleteConv(id: Long) = viewModelScope.launch {
        c.engine.stop(id)
        c.db.messageDao().deleteConv(id)
        c.db.conversationDao().delete(id)
        if (currentConv.value == id) selectConv(0)
    }

    fun deleteAll() = viewModelScope.launch {
        c.db.messageDao().deleteAll()
        c.db.conversationDao().deleteAll()
        selectConv(0)
        toast("Všechna vlákna smazána")
    }

    fun setMode(m: Mode) = c.settings.update { it.copy(mode = m.name) }

    // ------------------------------------------------------------ klíče

    fun addKey(p: ProviderId, label: String, raw: String) {
        if (raw.isBlank()) { toast("Vlož klíč"); return }
        viewModelScope.launch {
            busy.value = "Ověřuji klíč…"
            try {
                val hadKeys = c.keys.usable(p).isNotEmpty()
                val id = c.keys.add(p, label, raw)
                val res = runCatching { c.client.checkKey(p, c.catalog.baseUrl(p), raw.trim()) }
                c.keys.setStatus(id, res.getOrElse { "Chyba: " + describe(it) })
                if (res.isSuccess) {
                    toast("${p.title}: ${res.getOrNull()}")
                    busy.value = "Načítám modely…"
                    c.catalog.refresh(p)
                    c.catalog.autoBuild(onlyEmpty = hadKeys)
                } else toast("Klíč uložen, ale test selhal: " + describe(res.exceptionOrNull()!!))
            } finally {
                busy.value = null
            }
        }
    }

    fun testKey(id: Long) = viewModelScope.launch {
        val k = c.keys.get(id) ?: return@launch
        val p = ProviderId.of(k.provider) ?: return@launch
        val secret = c.keys.secret(k) ?: run { toast("Klíč nejde dešifrovat – smaž ho a vlož znovu"); return@launch }
        busy.value = "Testuji ${p.title}…"
        val res = runCatching { c.client.checkKey(p, c.catalog.baseUrl(p), secret) }
        val st = res.getOrElse { "Chyba: " + describe(it) }
        c.keys.setStatus(id, st)
        if (res.isSuccess && !k.enabled) c.keys.setEnabled(id, true)
        busy.value = null
        toast("${p.title}: $st")
    }

    fun toggleKey(id: Long, on: Boolean) = viewModelScope.launch { c.keys.setEnabled(id, on) }
    fun deleteKey(id: Long) = viewModelScope.launch { c.keys.delete(id); toast("Klíč smazán") }

    fun openUrl(ctx: Context, url: String) {
        // Vždy v hlavním prohlížeči, ne uvnitř appky.
        runCatching {
            ctx.startActivity(android.content.Intent(android.content.Intent.ACTION_VIEW, Uri.parse(url))
                .addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK))
        }.onFailure { toast("Nelze otevřít odkaz") }
    }

    /** „Přihlásit přes OpenRouter“ – OAuth PKCE, klíč se uloží sám. */
    fun openRouterLogin(ctx: Context) {
        val bytes = ByteArray(48).also { SecureRandom().nextBytes(it) }
        val verifier = Base64.encodeToString(bytes, Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING)
        val challenge = Base64.encodeToString(
            MessageDigest.getInstance("SHA-256").digest(verifier.toByteArray()),
            Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING,
        )
        c.settings.update { it.copy(oauthVerifier = verifier) }
        val url = "https://openrouter.ai/auth?callback_url=" + Uri.encode("airouter://oauth") +
            "&code_challenge=$challenge&code_challenge_method=S256"
        openUrl(ctx, url)
    }

    fun handleOAuth(uri: Uri) {
        val code = uri.getQueryParameter("code") ?: return
        val verifier = c.settings.value.oauthVerifier
        if (verifier.isBlank()) { toast("Přihlášení vypršelo, zkus to znovu"); return }
        viewModelScope.launch {
            busy.value = "Dokončuji přihlášení…"
            val res = runCatching { c.client.exchangeOpenRouterCode(code, verifier) }
            busy.value = null
            c.settings.update { it.copy(oauthVerifier = "") }
            res.onSuccess { key ->
                go(Screen.KEYS)
                addKey(ProviderId.OPENROUTER, "OpenRouter (přihlášení)", key)
            }.onFailure { toast("Přihlášení selhalo: " + describe(it)) }
        }
    }

    fun loadOrQuota() = viewModelScope.launch {
        val k = c.keys.usable(ProviderId.OPENROUTER).firstOrNull()?.second ?: run { toast("Chybí klíč OpenRouteru"); return@launch }
        orQuota.value = c.client.openRouterQuota(k)
        if (orQuota.value == null) toast("Stav kvóty se nepodařilo načíst")
    }

    // ------------------------------------------------------------ modely a řetězce

    fun refreshModels() = viewModelScope.launch {
        if (busy.value != null || System.currentTimeMillis() < refreshCooldownUntil.value) return@launch
        refreshCooldownUntil.value = System.currentTimeMillis() + 60_000
        busy.value = "Načítám katalog…"
        val r = c.catalog.refreshAll()
        busy.value = null
        toast(r)
    }

    fun autoBuild() = viewModelScope.launch {
        c.catalog.autoBuild(onlyEmpty = false)
        toast("Řetězce sestaveny znovu")
    }

    fun setHidden(m: ModelEntity, hidden: Boolean) = viewModelScope.launch { c.catalog.setHidden(m.provider, m.modelId, hidden) }
    fun unbreak(m: ModelEntity) = viewModelScope.launch { c.catalog.setBroken(m.provider, m.modelId, 0) }
    fun removeModel(m: ModelEntity) = viewModelScope.launch { c.catalog.removeModel(m.provider, m.modelId) }

    fun addCustomModel(p: ProviderId, id: String) {
        if (id.isBlank()) return
        viewModelScope.launch { c.catalog.addCustom(p, id, null); toast("Model přidán") }
    }

    private suspend fun chainOf(cat: Category) = c.catalog.chain(cat)

    fun moveChain(cat: Category, index: Int, dir: Int) = viewModelScope.launch {
        val l = chainOf(cat).toMutableList()
        val j = index + dir
        if (index !in l.indices || j !in l.indices) return@launch
        val tmp = l[index]; l[index] = l[j]; l[j] = tmp
        c.catalog.setChain(cat, l)
    }

    fun removeChain(cat: Category, index: Int) = viewModelScope.launch {
        val l = chainOf(cat).toMutableList()
        if (index in l.indices) l.removeAt(index)
        c.catalog.setChain(cat, l)
    }

    fun addChain(cat: Category, m: ModelEntity) = viewModelScope.launch {
        val l = chainOf(cat).toMutableList()
        if (l.none { it.provider == m.provider && it.modelId == m.modelId }) {
            l += ChainEntity(category = cat.name, position = l.size, provider = m.provider, modelId = m.modelId)
            c.catalog.setChain(cat, l)
        }
    }

    fun setLimit(p: ProviderId, rpm: Int, rpd: Int) = viewModelScope.launch {
        c.guard.setLimit(p, rpm, rpd)
        toast("Limity ${p.title} uloženy")
    }

    // ------------------------------------------------------------ aktualizace a hlášení

    /** 0 = nic, 1 = hledám, 2 = hotovo */
    val checkState = MutableStateFlow(0)
    val checkResult = MutableStateFlow<String?>(null)

    /** Pojistka proti opakovanému klepání: kontrola max. jednou za 30 s, katalog jednou za 60 s. */
    val checkCooldownUntil = MutableStateFlow(0L)
    val refreshCooldownUntil = MutableStateFlow(0L)

    fun checkUpdate() = viewModelScope.launch {
        if (checkState.value == 1) return@launch
        if (System.currentTimeMillis() < checkCooldownUntil.value) return@launch
        checkCooldownUntil.value = System.currentTimeMillis() + 30_000
        checkResult.value = null
        checkState.value = 1
        val r = c.updater.check(true)
        checkState.value = 2
        checkResult.value = r.fold(
            { if (it == null) "Máš nejnovější verzi ${BuildConfig.VERSION_NAME}" else "Nová verze ${it.tag} je připravená" },
            { "Kontrola selhala: " + describe(it) },
        )
        kotlinx.coroutines.delay(900)
        checkState.value = 0
    }

    /** Text otevřený ve čtečce přes celou obrazovku. */
    val readerText = MutableStateFlow<String?>(null)
    /** Má čtečka hned začít číst nahlas? */
    val readerSpeak = MutableStateFlow(false)
    fun openReader(t: String, speak: Boolean = false) { readerSpeak.value = speak; readerText.value = t }
    fun closeReader() { readerText.value = null; if (!settings.value.handsFree) stopSpeaking() }

    // ------------------------------------------------------------ hlas: čtení nahlas a hands-free

    val speaking: StateFlow<Boolean> = combine(c.speaker.speaking, c.premium.speaking) { a, b -> a || b }
        .stateIn(viewModelScope, SharingStarted.Eagerly, false)
    val speakIndex: StateFlow<Int> = combine(c.speaker.current, c.premium.current, c.premium.speaking) { a, b, ps -> if (ps) b else a }
        .stateIn(viewModelScope, SharingStarted.Eagerly, -1)
    val speakWord = c.speaker.word
    val premiumPaused = c.premium.paused
    val premiumPreparing = c.premium.preparing
    val premiumEngine = c.premium.engine
    val voices = c.speaker.voices
    val activeVoice = c.speaker.activeVoice
    fun refreshVoices() = c.speaker.refreshVoices()
    fun previewVoice(name: String) {
        c.settings.update { it.copy(ttsVoice = name, ttsEngine = cz.darkwest.airouter.voice.Tts.PHONE) }
        c.premium.stop()
        c.speaker.rate = settings.value.ttsRate; c.speaker.pitch = settings.value.ttsPitch
        c.speaker.preview(name)
    }

    private fun phoneSpeak(parts: List<cz.darkwest.airouter.voice.SpeechPart>, from: Int, tag: String) {
        val st = settings.value
        c.speaker.rate = st.ttsRate
        c.speaker.pitch = st.ttsPitch
        c.speaker.preferredVoice = st.ttsVoice
        c.speaker.speak(parts, from, tag)
    }

    /** Čte prémiovým hlasem (Gemini/Azure/ElevenLabs), když je k dispozici, jinak hlasem telefonu. */
    fun speak(parts: List<cz.darkwest.airouter.voice.SpeechPart>, from: Int, tag: String = "reader") {
        if (parts.isEmpty()) return
        c.speaker.stop()
        c.premium.stop()
        viewModelScope.launch {
            val st = settings.value
            val order = c.premium.order(st.ttsEngine)
            if (order.isEmpty()) phoneSpeak(parts, from, tag)
            else c.premium.play(parts, from, tag, order, st.ttsRate)
        }
    }

    fun stopSpeaking() { c.speaker.stop(); c.premium.stop() }

    /** ❚❚: prémiový hlas se pozastaví (bez nové syntézy), telefon se zastaví a pokračuje od stejné věty. */
    fun pauseSpeaking() { if (c.premium.speaking.value) c.premium.pause() else c.speaker.stop() }
    fun resumeSpeaking() = c.premium.resume()

    fun saveTtsKey(name: String, raw: String) = viewModelScope.launch {
        val label = when (name) {
            cz.darkwest.airouter.voice.Tts.KEY_AZURE -> "Azure hlas"
            cz.darkwest.airouter.net.WebSearch.KEY_TAVILY -> "Tavily hledání"
            else -> "ElevenLabs hlas"
        }
        c.keys.setNamed(name, label, raw)
        toast(if (raw.isBlank()) "Klíč smazán" else if (name.startsWith("WEB_")) "Klíč uložen" else "Klíč uložen – zkus ▶ Vyzkoušet hlas")
    }

    fun testVoice() = speak(
        cz.darkwest.airouter.voice.SpeechText.parts(
            "Dobrý večer. Vítejte u čtení odpovědí. Takhle bude znít každá odpověď: klidně, srozumitelně a s přirozenými pauzami.\n\nPřeji příjemný poslech."
        ), 0, "preview",
    )

    private val _listen = MutableSharedFlow<Unit>(extraBufferCapacity = 2)
    /** Požadavek otevřít rozpoznávání řeči (hands-free smyčka). */
    val listenRequests: SharedFlow<Unit> = _listen
    private var lastSpoken = Long.MAX_VALUE

    fun setHandsFree(on: Boolean) {
        lastSpoken = messages.value.lastOrNull()?.id ?: 0L
        c.settings.update { it.copy(handsFree = on) }
        if (on) {
            toast("Hands-free zapnuto: mluv, appka odpoví nahlas a zase poslouchá")
            _listen.tryEmit(Unit)
        } else {
            stopSpeaking()
            toast("Hands-free vypnuto")
        }
        AppLog.d("voice", "hands-free $on")
    }

    init {
        viewModelScope.launch {
            c.speaker.problem.collect { toast(it) }
        }
        viewModelScope.launch {
            c.speaker.finished.collect { tag -> if (tag == "auto" && settings.value.handsFree) _listen.tryEmit(Unit) }
        }
        viewModelScope.launch {
            c.premium.finished.collect { tag -> if (tag == "auto" && settings.value.handsFree) _listen.tryEmit(Unit) }
        }
        viewModelScope.launch { c.premium.problem.collect { toast(it) } }
        viewModelScope.launch {
            // prémiové hlasy došly → dočte hlas telefonu od stejné věty
            c.premium.fallback.collect { fb -> phoneSpeak(fb.parts, fb.from, fb.tag) }
        }
        viewModelScope.launch {
            // změna rychlosti za chodu: pokračuje se od aktuální věty, nezačíná se znovu
            settings.map { it.ttsRate to it.ttsPitch }.distinctUntilChanged().drop(1).collect { (r, pi) ->
                c.premium.setRate(r)
                if (c.speaker.speaking.value) {
                    c.speaker.rate = r; c.speaker.pitch = pi
                    c.speaker.restartFromCurrent()
                }
            }
        }
        viewModelScope.launch {
            messages.collect { list ->
                if (!settings.value.handsFree) return@collect
                val m = list.lastOrNull() ?: return@collect
                if (m.role != "assistant" || m.id <= lastSpoken && lastSpoken != Long.MAX_VALUE) return@collect
                if (lastSpoken == Long.MAX_VALUE) { lastSpoken = m.id; return@collect }
                when (m.status) {
                    cz.darkwest.airouter.data.MsgStatus.OK -> if (m.content.isNotBlank()) {
                        lastSpoken = m.id
                        speak(cz.darkwest.airouter.voice.SpeechText.parts(m.content), 0, "auto")
                    }
                    cz.darkwest.airouter.data.MsgStatus.ERROR, cz.darkwest.airouter.data.MsgStatus.PARTIAL -> {
                        lastSpoken = m.id
                        speak(cz.darkwest.airouter.voice.SpeechText.simple("Odpověď se nepovedla. Zkus to prosím znovu."), 0, "auto")
                    }
                }
            }
        }
    }

    val updStatus = c.downloader.status

    /** Stáhne aktualizaci přes systémové Stažené; když to nejde, otevře prohlížeč. */
    fun downloadUpdate(ctx: Context) {
        val up = update.value ?: return
        if (!c.downloader.start(up)) openUrl(ctx, up.apkUrl)
    }

    // ------------------------------------------------------------ záloha

    fun exportBackup(uri: Uri, password: String) = viewModelScope.launch {
        busy.value = "Šifruji zálohu…"
        val r = runCatching {
            val bytes = c.backup.export(password)
            kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
                c.appContext.contentResolver.openOutputStream(uri)?.use { it.write(bytes) } ?: error("Soubor nejde zapsat")
            }
        }
        busy.value = null
        toast(if (r.isSuccess) "Záloha uložena. Heslo si dobře zapamatuj." else "Záloha selhala: ${r.exceptionOrNull()?.message}")
        AppLog.d("backup", if (r.isSuccess) "export OK" else "export chyba ${r.exceptionOrNull()?.javaClass?.simpleName}")
    }

    fun importBackup(uri: Uri, password: String) = viewModelScope.launch {
        busy.value = "Obnovuji zálohu…"
        val r = runCatching {
            val bytes = kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
                c.appContext.contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: error("Soubor nejde přečíst")
            }
            c.backup.import(bytes, password)
        }
        busy.value = null
        toast(r.getOrElse { "Obnova selhala: ${it.message}" })
        AppLog.d("backup", if (r.isSuccess) "import OK" else "import chyba ${r.exceptionOrNull()?.javaClass?.simpleName}")
    }

    /** Tichá kontrola při každém otevření appky (max. jednou za 10 min). */
    fun autoCheck() = viewModelScope.launch { c.updater.check(false) }

    fun skipUpdate(n: Int) = c.settings.update { it.copy(skipUpdate = n) }

    fun loadReleases() = viewModelScope.launch {
        releases.value = runCatching { c.updater.history() }.getOrElse {
            toast("Historii verzí se nepodařilo načíst: " + describe(it)); emptyList()
        }
    }

    fun reportText(note: String): String {
        val s = settings.value
        val ks = keys.value
        val summary = listOf(
            "Režim: ${s.mode} | Preset: ${s.preset} | Temp: ${s.temperature} | Max tokenů: ${s.maxTokens} | Reasoning: ${s.reasoning} | LLM klasifikátor: ${s.llmClassifier}",
            "Klíče: " + ProviderId.entries.mapNotNull { p ->
                val l = ks.filter { it.provider == p.name }
                if (l.isEmpty()) null else "${p.title} ${l.count { it.enabled }}/${l.size} (${l.mapNotNull { it.lastStatus }.joinToString("; ").take(80)})"
            }.joinToString(" | ").ifBlank { "žádné" },
            "Modelů v katalogu: ${models.value.size} | Řetězce: " + Category.entries.joinToString(" ") { cat -> "${cat.short}=${chains.value.count { it.category == cat.name }}" },
            "Vláken: ${conversations.value.size}",
        )
        return c.reporter.text(note, summary)
    }

    fun sendReport(text: String) = viewModelScope.launch {
        busy.value = "Odesílám…"
        val r = runCatching { c.reporter.send(text) }
        busy.value = null
        if (r.isSuccess) { AppLog.clearCrash(); toast("Odesláno vývojáři, díky!") }
        else toast("Odeslání selhalo – použij Kopírovat")
    }
}
