package cz.darkwest.airouter.router

import cz.darkwest.airouter.Container
import cz.darkwest.airouter.core.Category
import cz.darkwest.airouter.core.Mode
import cz.darkwest.airouter.core.Presets
import cz.darkwest.airouter.core.ProviderId
import cz.darkwest.airouter.data.AppSettings
import cz.darkwest.airouter.data.ConversationEntity
import cz.darkwest.airouter.data.MessageEntity
import cz.darkwest.airouter.data.MsgStatus
import cz.darkwest.airouter.net.ApiException
import cz.darkwest.airouter.net.ChatMsg
import cz.darkwest.airouter.net.ChatRequest
import cz.darkwest.airouter.net.EmptyResponseException
import cz.darkwest.airouter.net.FirstTokenTimeout
import cz.darkwest.airouter.net.Net
import cz.darkwest.airouter.net.WebResult
import cz.darkwest.airouter.net.WebSearch
import kotlinx.coroutines.coroutineScope
import cz.darkwest.airouter.report.AppLog
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.supervisorScope
import kotlinx.coroutines.withContext
import java.net.SocketTimeoutException
import java.net.UnknownHostException
import java.util.concurrent.ConcurrentHashMap

data class Candidate(
    val provider: ProviderId,
    val model: String,
    val keyId: Long,
    val key: String,
    val ctx: Int,
) {
    val tag get() = "${provider.name}|$model"
    val label get() = "${provider.title} ${model.substringAfterLast('/')}"
}

private enum class Action { NEXT, RETRY_NO_REASONING, RETRY_SHORTER, ABORT }

private const val FIRST_TOKEN_MS = 20_000L

/**
 * Srdce aplikace: klasifikace, výběr kandidátů, streamování a tichý fallback.
 * Běží v aplikačním scope, takže odpověď se nepřeruší při otočení displeje ani přepnutí appky.
 */
class ChatEngine(private val c: Container) {
    private val msgs get() = c.db.messageDao()
    private val convs get() = c.db.conversationDao()
    private val jobs = ConcurrentHashMap<Long, Job>()

    private val _running = MutableStateFlow<Set<Long>>(emptySet())
    val running: StateFlow<Set<Long>> = _running

    /** convId -> "PROVIDER|model", který se právě zkouší (pro svícení v řetězci). */
    private val _active = MutableStateFlow<Map<Long, String>>(emptyMap())
    val active: StateFlow<Map<Long, String>> = _active

    private fun now() = System.currentTimeMillis()

    suspend fun newConversation(firstText: String): Long =
        convs.insert(ConversationEntity(title = firstText.replace('\n', ' ').take(60), createdAt = now(), updatedAt = now()))

    private fun launchFor(convId: Long, block: suspend () -> Unit) {
        if (jobs[convId]?.isActive == true) return
        val job = c.scope.launch {
            _running.update { it + convId }
            try {
                block()
            } catch (e: CancellationException) {
                throw e
            } catch (e: Throwable) {
                AppLog.e("engine", e)
            } finally {
                _running.update { it - convId }
                _active.update { it - convId }
                jobs.remove(convId)
            }
        }
        jobs[convId] = job
    }

    fun stop(convId: Long) {
        jobs[convId]?.cancel()
    }

    fun send(convId: Long, text: String, images: List<String> = emptyList()) = launchFor(convId) {
        val s = c.settings.value
        val userId = msgs.insert(MessageEntity(convId = convId, role = "user", content = text, createdAt = now(),
            images = images.joinToString("\n").ifBlank { null }))
        convs.touch(convId, now())
        val mode = Mode.entries.firstOrNull { it.name == s.mode } ?: Mode.AUTO
        AppLog.d("engine", "odesílám (${mode.name}, ${text.length} znaků)")
        if (mode == Mode.COMPARE) {
            compare(convId, userId, s)
            return@launchFor
        }
        val cat = classify(text, s, mode)
        val cands = candidates(cat, s, mode, exclude = emptySet(), vision = needsVision(msgs.list(convId)))
        val aId = msgs.insert(
            MessageEntity(convId = convId, role = "assistant", content = "", createdAt = now(), status = MsgStatus.STREAMING, category = cat.name)
        )
        val history = msgs.list(convId).filter { it.id != aId }
        val web = webFor(convId, history, s, cat)
        run(convId, aId, cands, history, s, "", emptyList(), web)
    }

    /** Znovu vygeneruje chybovou nebo nepovedenou odpověď. */
    fun retry(messageId: Long) {
        c.scope.launch {
            val m = msgs.get(messageId) ?: return@launch
            launchFor(m.convId) {
                val s = c.settings.value
                val history = msgs.list(m.convId).filter { it.id < m.id }
                val lastUser = history.lastOrNull { it.role == "user" }?.content.orEmpty()
                val cat = Category.entries.firstOrNull { it.name == m.category } ?: Heuristic.classify(lastUser)
                val mode = Mode.entries.firstOrNull { it.name == s.mode } ?: Mode.AUTO
                val cands = if (m.compareGroup != null && m.provider != null && m.model != null)
                    single(ProviderId.of(m.provider), m.model)
                else candidates(cat, s, if (mode == Mode.COMPARE) Mode.AUTO else mode, emptySet(), needsVision(history))
                msgs.update(m.copy(content = "", status = MsgStatus.STREAMING, error = null, fallbackFrom = null))
                val web = webFor(m.convId, history, s, cat)
                run(m.convId, m.id, cands, history, s, "", emptyList(), web)
            }
        }
    }

    /** Dokončí useknutou odpověď jiným modelem. */
    fun continueWithOther(messageId: Long) {
        c.scope.launch {
            val m = msgs.get(messageId) ?: return@launch
            launchFor(m.convId) {
                val s = c.settings.value
                val history = msgs.list(m.convId).filter { it.id < m.id }
                val lastUser = history.lastOrNull { it.role == "user" }?.content.orEmpty()
                val cat = Category.entries.firstOrNull { it.name == m.category } ?: Heuristic.classify(lastUser)
                val exclude = setOfNotNull(if (m.provider != null && m.model != null) "${m.provider}|${m.model}" else null)
                val cands = candidates(cat, s, Mode.AUTO, exclude, needsVision(history))
                val partial = m.content
                msgs.update(m.copy(status = MsgStatus.STREAMING, error = null))
                val extra = listOf(
                    ChatMsg("assistant", partial),
                    ChatMsg("user", "Pokračuj přesně tam, kde předchozí text skončil. Nic neopakuj, jen navaž."),
                )
                run(m.convId, m.id, cands, history, s, partial, extra)
            }
        }
    }

    fun choose(messageId: Long) {
        c.scope.launch {
            val m = msgs.get(messageId) ?: return@launch
            val g = m.compareGroup ?: return@launch
            msgs.unselectGroup(g)
            msgs.select(m.id)
        }
    }

    // ---------------------------------------------------------------- klasifikace

    private suspend fun classify(text: String, s: AppSettings, mode: Mode): Category {
        val h = Heuristic.classify(text)
        if (mode != Mode.AUTO || !s.llmClassifier) return h
        val cand = candidates(Category.FAST, s, Mode.AUTO, emptySet()).firstOrNull() ?: return h
        return try {
            val req = ChatRequest(
                cand.provider, c.catalog.baseUrl(cand.provider), cand.key, cand.model,
                listOf(
                    ChatMsg("system", "Zařaď dotaz uživatele do jedné kategorie. Odpověz POUZE jedním slovem: FAST, CODE, LONG_CONTEXT nebo REASONING."),
                    ChatMsg("user", text.take(2000)),
                ),
                0.0, 8, null,
            )
            val ans = c.client.complete(req, timeoutMs = 3500)
            c.guard.record(cand.provider, cand.model, Tokens.of(text.take(2000)) + 20, true)
            (Heuristic.parseLlm(ans) ?: h).also { AppLog.d("engine", "klasifikátor: $ans -> ${it.name}") }
        } catch (e: CancellationException) {
            throw e
        } catch (e: Throwable) {
            AppLog.d("engine", "klasifikátor selhal (${e.javaClass.simpleName}), používám heuristiku ${h.name}")
            h
        }
    }

    // ---------------------------------------------------------------- kandidáti

    private suspend fun addModel(out: MutableList<Candidate>, p: ProviderId?, model: String) {
        if (p == null || model.isBlank()) return
        val m = c.catalog.model(p.name, model)
        if (m != null && m.brokenUntil > now()) return
        for ((k, secret) in c.keys.usable(p)) out += Candidate(p, model, k.id, secret, m?.contextLength ?: 32_768)
    }

    private suspend fun single(p: ProviderId?, model: String): List<Candidate> {
        val out = mutableListOf<Candidate>()
        if (p == null) return out
        val m = c.catalog.model(p.name, model)
        for ((k, secret) in c.keys.usable(p)) out += Candidate(p, model, k.id, secret, m?.contextLength ?: 32_768)
        return out
    }

    /** Je v posledních dotazech fotka? Pak musí odpovídat model, který vidí obrázky. */
    private fun needsVision(history: List<MessageEntity>) =
        history.filter { it.role == "user" }.takeLast(3).any { !it.images.isNullOrBlank() }

    suspend fun candidates(cat: Category, s: AppSettings, mode: Mode, exclude: Set<String>, vision: Boolean = false): List<Candidate> {
        val out = mutableListOf<Candidate>()
        if (vision) {
            // fotka: ruční model jen když vidí, jinak nejlepší „vidící“ modely napříč poskytovateli
            val mp = ProviderId.of(s.manualProvider)
            if (mode == Mode.MANUAL && mp != null && cz.darkwest.airouter.core.Vision.ok(mp, s.manualModel)) addModel(out, mp, s.manualModel)
            val pool = c.catalog.visionPool()
            // Gemini (nejlepší na fotky) dostane víc pokusů: různé verze mají oddělené limity i přetížení
            val groups = pool.groupBy { it.provider }.map { (p, l) -> l.take(if (p == ProviderId.GEMINI.name) 5 else 2) }
            for (round in 0 until 5) for (g in groups) g.getOrNull(round)?.let { addModel(out, ProviderId.of(it.provider), it.modelId) }
        } else {
            if (mode == Mode.MANUAL) addModel(out, ProviderId.of(s.manualProvider), s.manualModel)
            for (e in c.catalog.chain(cat)) addModel(out, ProviderId.of(e.provider), e.modelId)
            if (out.isEmpty()) {
                for (other in Category.entries) for (e in c.catalog.chain(other)) addModel(out, ProviderId.of(e.provider), e.modelId)
            }
        }
        val now = now()
        val ok = mutableListOf<Candidate>()
        val full = mutableListOf<Candidate>()
        val cooling = mutableListOf<Candidate>()
        for (cand in out.distinctBy { "${it.tag}|${it.keyId}" }) {
            if (cand.tag in exclude) continue
            when {
                c.guard.cooldownUntil(cand.provider, cand.model) > now -> cooling += cand
                c.guard.level(cand.provider) == Level.FULL -> full += cand
                else -> ok += cand
            }
        }
        // Kandidáti u limitu jdou na konec, „chladnoucí“ jen když nic jiného není.
        return ok + full + if (ok.isEmpty() && full.isEmpty()) cooling else emptyList()
    }

    /** Preset + moje pravidla + pravidla pro konkrétní model, poskládané do jedné system zprávy. */
    private fun systemPrompt(s: AppSettings, cand: Candidate, web: WebResult? = null): String? {
        val preset = if (s.preset == "CUSTOM") s.customSystem else Presets.byId(s.preset).prompt
        val model = s.modelRules[cz.darkwest.airouter.data.Rules.key(cand.provider.name, cand.model)].orEmpty()
        val date = "Dnes je ${WebSearch.today()}."
        val webPart = web?.takeIf { it.ok }?.prompt().orEmpty()
        return listOf(date, preset, s.globalRules, model, webPart).map { it.trim() }.filter { it.isNotEmpty() }
            .joinToString("\n\n").ifBlank { null }
    }

    /** Hledání na webu před odpovědí (Tavily). Vrací null, když se hledat nemá. */
    private suspend fun webFor(convId: Long, history: List<MessageEntity>, s: AppSettings, cat: Category): WebResult? {
        val users = history.filter { it.role == "user" }
        val text = users.lastOrNull()?.content ?: return null
        if (!users.last().images.isNullOrBlank()) return null  // dotaz k fotce: web nepomůže, jen zdržuje a mate
        if (!WebSearch.wanted(s.webMode, text, cat == Category.CODE)) return null
        _active.update { it + (convId to "web") }
        val q = WebSearch.query(text, users.dropLast(1).lastOrNull()?.content)
        return WebSearch.search(c.client, c.keys, q)
    }

    private fun webNote(web: WebResult?): String = when {
        web == null -> ""
        web.ok -> web.footer()
        else -> "\n\n---\n🌐 _Hledání na webu nevyšlo (${web.problem}). Odpověď je bez ověření z internetu._"
    }

    // ---------------------------------------------------------------- běh s fallbackem

    private suspend fun run(
        convId: Long,
        aId: Long,
        cands: List<Candidate>,
        history: List<MessageEntity>,
        s: AppSettings,
        prefix: String,
        extra: List<ChatMsg>,
        web: WebResult? = null,
    ) {
        val vision = needsVision(history)
        val firstMs = if (vision) 60_000L else FIRST_TOKEN_MS  // zpracování fotky trvá déle
        val imgCache = HashMap<String, String?>()
        val imgOf: (MessageEntity) -> List<String> = { m ->
            cz.darkwest.airouter.data.Images.split(m.images).mapNotNull { n ->
                imgCache.getOrPut(n) { cz.darkwest.airouter.data.Images.dataUrl(c.appContext, n) }
            }
        }
        if (cands.isEmpty()) {
            finish(aId) {
                it.copy(
                    status = MsgStatus.ERROR, content = prefix,
                    error = if (needsVision(history)) "Žádný dostupný model, který vidí fotky. Nejlepší je Gemini klíč (zdarma) – umí číst text z fotky i překládat. Umí to i Groq (Llama 4) a Mistral."
                        else "Žádný dostupný model. Přidej API klíč (Nastavení → API klíče) nebo počkej, až se uvolní limity.",
                )
            }
            return
        }
        val failures = mutableListOf<String>()
        var first: Candidate? = null
        var rateHits = 0
        for (cand in cands) {
            if (first == null) first = cand
            _active.update { it + (convId to cand.tag) }
            var reasoning: String? = if (s.reasoning != "off") s.reasoning else null
            // fotka: Gemini jinak dlouho „přemýšlí“ – stačí nízké uvažování, odpoví rychleji
            if (vision && reasoning == null && cand.provider == ProviderId.GEMINI) reasoning = "low"
            var ctxFactor = 1.0
            var attempt = 0
            var nextCandidate = false
            var netRetried = false
            var busyRetried = false
            while (attempt < 3 && !nextCandidate) {
                attempt++
                val messages = ContextBuilder.build(history, systemPrompt(s, cand, web), (cand.ctx * ctxFactor).toInt(), s.maxTokens, imgOf) + extra
                val req = ChatRequest(cand.provider, c.catalog.baseUrl(cand.provider), cand.key, cand.model, messages,
                    s.temperature.toDouble(), s.maxTokens, reasoning)
                val start = now()
                val sb = StringBuilder(prefix)
                var got = false
                var lastFlush = 0L
                try {
                    coroutineScope {
                        // Když model do 20 s nezačne odpovídat, jdeme na dalšího (jen před prvním slovem).
                        val watchdog = launch { delay(firstMs); if (!got) throw FirstTokenTimeout((firstMs / 1000).toInt()) }
                        try {
                            c.client.stream(req).collect { d ->
                                got = true
                                sb.append(d)
                                val t = now()
                                if (t - lastFlush > 90) {
                                    lastFlush = t
                                    msgs.setContent(aId, sb.toString())
                                }
                            }
                        } finally {
                            watchdog.cancel()
                        }
                    }
                    if (!got) throw EmptyResponseException()
                    val ms = now() - start
                    c.guard.record(cand.provider, cand.model, Tokens.of(messages) + Tokens.of(sb.toString()), true)
                    c.keys.setStatus(cand.keyId, "OK")
                    val fb = first
                    finish(aId) {
                        it.copy(
                            content = sb.toString() + webNote(web), status = MsgStatus.OK, error = null,
                            provider = cand.provider.name, model = cand.model, latencyMs = ms,
                            fallbackFrom = if (fb != null && fb != cand) fb.label else null,
                        )
                    }
                    AppLog.d("engine", "OK ${cand.label} ${ms} ms${if (failures.isNotEmpty()) " po ${failures.size} chybách" else ""}")
                    convs.touch(convId, now())
                    return
                } catch (e: CancellationException) {
                    withContext(NonCancellable) {
                        finish(aId) {
                            it.copy(
                                content = sb.toString(),
                                status = if (sb.length > prefix.length) MsgStatus.PARTIAL else MsgStatus.ERROR,
                                error = "Zastaveno", provider = cand.provider.name, model = cand.model,
                            )
                        }
                    }
                    throw e
                } catch (e: Throwable) {
                    c.guard.record(cand.provider, cand.model, 0, false)
                    AppLog.d("engine", "CHYBA ${cand.label}: ${describe(e)} ${(e as? ApiException)?.body?.take(160).orEmpty()}")
                    if (got) {
                        // Už se něco zobrazilo – nepřepínáme potichu, nabídneme „Dokončit jiným modelem“.
                        finish(aId) {
                            it.copy(content = sb.toString(), status = MsgStatus.PARTIAL, error = describe(e),
                                provider = cand.provider.name, model = cand.model)
                        }
                        return
                    }
                    if (Net.isNetworkDrop(e)) {
                        // Výpadek sítě (přepnutí Wi-Fi/data, uspaný telefon): počkáme a zkusíme stejný model znovu.
                        if (!netRetried && Net.waitOnline(c.appContext, 15_000)) {
                            netRetried = true
                            AppLog.d("engine", "síť zpět, zkouším znovu ${cand.label}")
                            continue
                        }
                        if (!Net.online(c.appContext)) {
                            finish(aId) { it.copy(status = MsgStatus.ERROR, content = prefix, error = "Nejsi připojen k internetu. Až bude síť, dej Zkusit znovu.") }
                            return
                        }
                    }
                    // přetížený server („high demand“, 503) bývá za pár vteřin OK – jednou to zkusíme znovu
                    if (e is ApiException && (e.code == 503 || e.code == 500) && !busyRetried &&
                        listOf("high demand", "overloaded", "unavailable", "try again", "temporarily").any { it in e.body.lowercase() }) {
                        busyRetried = true
                        AppLog.d("engine", "${cand.label} přetížený, za 3 s znovu")
                        delay(3000)
                        continue
                    }
                    failures += "${cand.label}: ${describe(e)}"
                    when (handle(e, cand, reasoning != null, ctxFactor)) {
                        Action.RETRY_NO_REASONING -> reasoning = null
                        Action.RETRY_SHORTER -> ctxFactor /= 2
                        Action.NEXT -> nextCandidate = true
                        Action.ABORT -> {
                            finish(aId) { it.copy(status = MsgStatus.ERROR, content = prefix, error = "Nejsi připojen k internetu.") }
                            return
                        }
                    }
                    if (e is ApiException && e.code == 429) {
                        rateHits++
                        if (rateHits >= 2) delay(600L * rateHits.coerceAtMost(4))
                    }
                }
            }
        }
        finish(aId) {
            it.copy(status = MsgStatus.ERROR, content = prefix,
                error = "Všechny modely selhaly:\n" + failures.takeLast(8).joinToString("\n"))
        }
    }

    private suspend fun finish(id: Long, f: (MessageEntity) -> MessageEntity) {
        val m = msgs.get(id) ?: return
        msgs.update(f(m))
    }

    private suspend fun handle(e: Throwable, cand: Candidate, hadReasoning: Boolean, ctxFactor: Double): Action {
        if (e !is ApiException) return Action.NEXT
        val body = e.body.lowercase()
        return when (e.code) {
            429 -> {
                val daily = listOf("per-day", "per day", "daily", "rpd", "free-models-per-day", "quota").any { it in body }
                val until = if (daily) c.guard.nextReset(cand.provider) else now() + (e.retryAfterSec ?: 60L) * 1000
                c.guard.cooldown(cand.tag, until)
                Action.NEXT
            }
            401 -> {
                c.keys.setStatus(cand.keyId, "Neplatný klíč (401) – vypnut")
                c.keys.setEnabled(cand.keyId, false)
                Action.NEXT
            }
            403 -> {
                c.keys.setStatus(cand.keyId, "Přístup odepřen (403)")
                Action.NEXT
            }
            402, 404 -> {
                c.catalog.setBroken(cand.provider.name, cand.model, now() + 24 * 3600_000L)
                Action.NEXT
            }
            400, 422 -> when {
                listOf("image", "vision", "multimodal", "image_url").any { it in body } -> Action.NEXT  // model nevidí fotky – jen přeskočit
                listOf("context", "too long", "maximum", "length", "tokens").any { it in body } && ctxFactor > 0.2 -> Action.RETRY_SHORTER
                hadReasoning -> Action.RETRY_NO_REASONING
                else -> {
                    c.catalog.setBroken(cand.provider.name, cand.model, now() + 6 * 3600_000L)
                    Action.NEXT
                }
            }
            413 -> if (ctxFactor > 0.2) Action.RETRY_SHORTER else Action.NEXT
            else -> Action.NEXT
        }
    }

    // ---------------------------------------------------------------- Compare mode

    private suspend fun compare(convId: Long, userId: Long, s: AppSettings) {
        fun parse(v: String): Pair<ProviderId?, String> = ProviderId.of(v.substringBefore('|')) to v.substringAfter('|', "")
        var (pa, ma) = parse(s.cmpA)
        var (pb, mb) = parse(s.cmpB)
        if (pa == null || ma.isBlank()) {
            val f = c.catalog.chain(Category.FAST).firstOrNull()
            pa = ProviderId.of(f?.provider); ma = f?.modelId.orEmpty()
        }
        if (pb == null || mb.isBlank()) {
            val r = c.catalog.chain(Category.REASONING).firstOrNull { "${it.provider}|${it.modelId}" != "${pa?.name}|$ma" }
                ?: c.catalog.chain(Category.CODE).firstOrNull { "${it.provider}|${it.modelId}" != "${pa?.name}|$ma" }
            pb = ProviderId.of(r?.provider); mb = r?.modelId.orEmpty()
        }
        val history = msgs.list(convId)
        val aId = msgs.insert(MessageEntity(convId = convId, role = "assistant", content = "", createdAt = now(),
            status = MsgStatus.STREAMING, compareGroup = userId, selected = true, provider = pa?.name, model = ma))
        val bId = msgs.insert(MessageEntity(convId = convId, role = "assistant", content = "", createdAt = now(),
            status = MsgStatus.STREAMING, compareGroup = userId, selected = false, provider = pb?.name, model = mb))
        val web = webFor(convId, history, s, Heuristic.classify(history.lastOrNull { it.role == "user" }?.content.orEmpty()))
        supervisorScope {
            launch { run(convId, aId, single(pa, ma), history, s, "", emptyList(), web) }
            launch { run(convId, bId, single(pb, mb), history, s, "", emptyList(), web) }
        }
    }
}

fun describe(e: Throwable): String = when (e) {
    is ApiException -> when (e.code) {
        429 -> "limit vyčerpán (429)"
        401 -> "neplatný klíč (401)"
        403 -> "přístup odepřen (403)"
        402 -> "model není zdarma (402)"
        404 -> "model nenalezen (404)"
        400, 422 -> "server odmítl dotaz (${e.code})"
        413 -> "dotaz je moc dlouhý (413)"
        in 500..599 -> "chyba serveru (${e.code})"
        else -> "chyba ${e.code}"
    }
    is SocketTimeoutException -> "vypršel čas"
    is UnknownHostException -> "bez internetu"
    is FirstTokenTimeout -> e.message ?: "pomalá odpověď"
    is java.io.IOException -> "výpadek spojení"
    is EmptyResponseException -> "prázdná odpověď"
    else -> (e.message ?: e.javaClass.simpleName).take(80)
}
