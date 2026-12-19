package cz.darkwest.airouter.router

import cz.darkwest.airouter.core.Category
import cz.darkwest.airouter.core.ProviderId
import cz.darkwest.airouter.data.ChainDao
import cz.darkwest.airouter.data.ChainEntity
import cz.darkwest.airouter.data.KeyRepo
import cz.darkwest.airouter.data.ModelDao
import cz.darkwest.airouter.data.ModelEntity
import cz.darkwest.airouter.data.SettingsStore
import cz.darkwest.airouter.net.ChatClient
import cz.darkwest.airouter.report.AppLog

/** Katalog free modelů + automatické sestavení řetězců pro jednotlivé kategorie. */
class Catalog(
    private val models: ModelDao,
    private val chains: ChainDao,
    private val keys: KeyRepo,
    private val client: ChatClient,
    private val settings: SettingsStore,
) {
    val modelsFlow = models.all()
    val chainsFlow = chains.all()

    fun baseUrl(p: ProviderId): String = if (p == ProviderId.CUSTOM) settings.value.customBaseUrl.trim() else p.baseUrl

    private val nonChat = Regex(
        "embed|whisper|tts|guard|rerank|moderation|transcri|audio|imagen|veo|image-gen|aqa|learnlm|playai|orpheus|-vision-only|ocr|safety|prompt-guard",
        RegexOption.IGNORE_CASE,
    )

    /** Záložní modely, když služba neumí vypsat seznam (názvy neověřené). */
    private val seeds = mapOf(
        ProviderId.COHERE to listOf("command-a-03-2025", "command-r-plus-08-2024", "command-r7b-12-2024"),
    )

    private fun guessCtx(id: String): Int {
        val s = id.lowercase()
        return when {
            "gemini" in s -> 1_000_000
            "1m" in s -> 1_000_000
            "200k" in s -> 200_000
            "128k" in s -> 128_000
            "32k" in s -> 32_000
            else -> 32_768
        }
    }

    private fun guessReasoning(id: String): Boolean {
        val s = id.lowercase()
        return listOf("r1", "reason", "think", "qwq", "gpt-oss", "magistral", "gemini-2.5", "gemini-3", "o3", "o4").any { it in s }
    }

    suspend fun refresh(p: ProviderId): Result<Int> = runCatching {
        val key = keys.usable(p).firstOrNull()?.second ?: error("Chybí zapnutý klíč")
        val base = baseUrl(p)
        require(base.startsWith("http")) { "Chybí adresa endpointu" }
        val now = System.currentTimeMillis()
        val remote = runCatching { client.listModels(p, base, key) }.getOrElse { e ->
            seeds[p]?.map { cz.darkwest.airouter.net.RemoteModel(it, null, true, false) } ?: throw e
        }.filter { it.free && !nonChat.containsMatchIn(it.id) }
        val old = models.byProvider(p.name).associateBy { it.modelId }
        models.upsert(remote.map { r ->
            val o = old[r.id]
            ModelEntity(
                provider = p.name,
                modelId = r.id,
                contextLength = r.context ?: o?.contextLength ?: guessCtx(r.id),
                free = r.free,
                supportsReasoning = r.reasoning || guessReasoning(r.id),
                hidden = o?.hidden ?: false,
                custom = false,
                fetchedAt = now,
                brokenUntil = o?.brokenUntil ?: 0,
            )
        })
        models.deleteStale(p.name, now)
        chains.deleteMissing()
        AppLog.d("catalog", "${p.title}: ${remote.size} modelů")
        remote.size
    }

    suspend fun refreshAll(): String {
        val ps = keys.providersWithKeys()
        if (ps.isEmpty()) return "Nejdřív přidej aspoň jeden API klíč."
        val parts = ps.map { p ->
            val r = refresh(p)
            if (r.isSuccess) "${p.title}: ${r.getOrNull()}" else "${p.title}: chyba"
        }
        autoBuild(onlyEmpty = true)
        return parts.joinToString(" · ")
    }

    suspend fun addCustom(p: ProviderId, id: String, ctx: Int?) {
        models.upsert(listOf(ModelEntity(p.name, id.trim(), ctx ?: guessCtx(id), free = true,
            supportsReasoning = guessReasoning(id), custom = true, fetchedAt = System.currentTimeMillis())))
    }

    suspend fun removeModel(p: String, id: String) {
        models.delete(p, id)
        chains.deleteMissing()
    }

    suspend fun setHidden(p: String, id: String, hidden: Boolean) = models.setHidden(p, id, hidden)

    fun score(cat: Category, m: ModelEntity): Int {
        val id = m.modelId.lowercase()
        fun has(vararg k: String) = k.any { it in id }
        if (nonChat.containsMatchIn(id)) return -100
        val small = has("flash", "lite", "instant", "8b", "7b", "9b", "3b", "1b", "mini", "small", "nano", "haiku", "scout")
        val big = has("pro", "large", "70b", "72b", "120b", "235b", "405b", "480b", "671b", "maverick", "kimi", "-v3", "glm")
        val reason = m.supportsReasoning || has("r1", "reason", "think", "qwq", "gpt-oss", "magistral")
        val code = has("code", "coder", "codestral", "devstral")
        var s = 0
        when (cat) {
            Category.FAST -> {
                if (small) s += 6
                if (big) s -= 3
                if (has("r1", "think", "qwq")) s -= 5
                if (m.provider == ProviderId.GROQ.name || m.provider == ProviderId.CEREBRAS.name) s += 4
            }
            Category.CODE -> {
                if (code) s += 8
                if (big) s += 3
                if (reason) s += 1
                if (small) s -= 2
            }
            Category.LONG_CONTEXT -> {
                s += when {
                    m.contextLength >= 1_000_000 -> 9
                    m.contextLength >= 200_000 -> 7
                    m.contextLength >= 128_000 -> 5
                    m.contextLength >= 64_000 -> 2
                    else -> -6
                }
                if (has("gemini")) s += 2
            }
            Category.REASONING -> {
                if (reason) s += 6
                if (big) s += 3
                if (small) s -= 2
            }
        }
        // OpenRouter má malou denní kvótu (50/den), proto ho router šetří na konec.
        if (m.provider == ProviderId.OPENROUTER.name) s -= 2
        return s
    }

    /** Sestaví řetězce: nejlepší modely, poskytovatelé se střídají, aby nešli dva stejní za sebou. */
    suspend fun autoBuild(onlyEmpty: Boolean) {
        val withKeys = keys.providersWithKeys().map { it.name }.toSet()
        val now = System.currentTimeMillis()
        val pool = models.list().filter { !it.hidden && it.free && it.provider in withKeys && it.brokenUntil < now }
        for (cat in Category.entries) {
            if (onlyEmpty && chains.byCategory(cat.name).isNotEmpty()) continue
            val ranked = pool.map { it to score(cat, it) }.filter { it.second > -50 }
                .sortedByDescending { it.second }.map { it.first }
            val groups = ranked.groupBy { it.provider }.values.map { it.take(2) }
                .sortedByDescending { score(cat, it.first()) }
            val out = mutableListOf<ModelEntity>()
            var round = 0
            while (out.size < 6) {
                var added = false
                for (g in groups) {
                    if (round < g.size) {
                        out += g[round]; added = true
                        if (out.size >= 6) break
                    }
                }
                if (!added) break
                round++
            }
            chains.replace(cat.name, out.map { ChainEntity(category = cat.name, position = 0, provider = it.provider, modelId = it.modelId) })
        }
    }

    /** Modely, které vidí fotky, seřazené od nejlepšího (jen poskytovatelé s klíčem). */
    suspend fun visionPool(): List<ModelEntity> {
        val withKeys = keys.providersWithKeys().map { it.name }.toSet()
        val now = System.currentTimeMillis()
        return models.list().filter {
            val p = ProviderId.of(it.provider)
            p != null && !it.hidden && it.free && it.provider in withKeys && it.brokenUntil < now && cz.darkwest.airouter.core.Vision.ok(p, it.modelId)
        }.sortedByDescending { cz.darkwest.airouter.core.Vision.score(ProviderId.of(it.provider)!!, it.modelId) }
    }

    suspend fun chain(cat: Category) = chains.byCategory(cat.name)
    suspend fun setChain(cat: Category, list: List<ChainEntity>) = chains.replace(cat.name, list)
    suspend fun model(p: String, id: String) = models.get(p, id)
    suspend fun setBroken(p: String, id: String, until: Long) = models.setBroken(p, id, until)
}
