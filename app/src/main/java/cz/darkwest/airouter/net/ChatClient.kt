package cz.darkwest.airouter.net

import cz.darkwest.airouter.core.ProviderId
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.addJsonObject
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonArray
import kotlinx.serialization.json.putJsonObject
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.math.BigDecimal
import java.util.concurrent.TimeUnit

class ApiException(val code: Int, val body: String, val retryAfterSec: Long?) :
    Exception("HTTP $code: ${body.take(300)}")

class EmptyResponseException : Exception("Prázdná odpověď")

data class ChatMsg(val role: String, val content: String, val images: List<String> = emptyList())

data class ChatRequest(
    val provider: ProviderId,
    val baseUrl: String,
    val apiKey: String,
    val model: String,
    val messages: List<ChatMsg>,
    val temperature: Double,
    val maxTokens: Int,
    val reasoning: String?,
)

data class RemoteModel(val id: String, val context: Int?, val free: Boolean, val reasoning: Boolean)

/** Jeden klient pro všechny poskytovatele – všichni mluví OpenAI-kompatibilním API. */
class ChatClient {
    val http: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(12, TimeUnit.SECONDS)
        .readTimeout(90, TimeUnit.SECONDS)  // fotky a uvažování: první bajty můžou trvat dlouho, hlídá to watchdog
        .writeTimeout(30, TimeUnit.SECONDS)
        .retryOnConnectionFailure(true)
        .build()

    private val json = Json { ignoreUnknownKeys = true }
    private val jsonType = "application/json; charset=utf-8".toMediaType()

    private fun body(r: ChatRequest, stream: Boolean): String = buildJsonObject {
        put("model", r.model)
        putJsonArray("messages") {
            r.messages.forEach { m ->
                addJsonObject {
                    put("role", m.role)
                    if (m.images.isEmpty()) put("content", m.content)
                    else putJsonArray("content") {
                        addJsonObject { put("type", "text"); put("text", m.content.ifBlank { "Co je na obrázku?" }) }
                        m.images.forEach { url ->
                            addJsonObject { put("type", "image_url"); putJsonObject("image_url") { put("url", url) } }
                        }
                    }
                }
            }
        }
        put("temperature", r.temperature)
        put("max_tokens", r.maxTokens)
        put("stream", stream)
        // Reasoning posíláme jen když je zapnutý – jinak by ho některá API odmítla.
        if (r.reasoning != null) {
            if (r.provider == ProviderId.OPENROUTER) putJsonObject("reasoning") { put("effort", r.reasoning) }
            else put("reasoning_effort", r.reasoning)
        }
    }.toString()

    private fun Request.Builder.auth(p: ProviderId, key: String): Request.Builder {
        header("Authorization", "Bearer $key")
        if (p == ProviderId.OPENROUTER) {
            header("HTTP-Referer", "https://github.com/Darkwest21/eldorador")
            header("X-Title", "Eldorador")
        }
        return this
    }

    private fun chatRequest(r: ChatRequest, stream: Boolean): Request = Request.Builder()
        .url(r.baseUrl.trimEnd('/') + "/chat/completions")
        .auth(r.provider, r.apiKey)
        .apply { if (stream) header("Accept", "text/event-stream") }
        .post(body(r, stream).toRequestBody(jsonType))
        .build()

    /** Streamování přes SSE. Zrušení korutiny okamžitě zruší i HTTP spojení. */
    fun stream(r: ChatRequest): Flow<String> = callbackFlow {
        val call = http.newCall(chatRequest(r, true))
        launch(Dispatchers.IO) {
            try {
                call.execute().use { res ->
                    if (!res.isSuccessful) {
                        throw ApiException(res.code, res.body?.string().orEmpty(), res.header("Retry-After")?.trim()?.toLongOrNull())
                    }
                    val src = res.body?.source() ?: throw EmptyResponseException()
                    while (true) {
                        val line = src.readUtf8Line() ?: break
                        if (line.isEmpty() || line.startsWith(":")) continue
                        if (!line.startsWith("data:")) continue
                        val data = line.removePrefix("data:").trim()
                        if (data == "[DONE]") break
                        val obj = runCatching { json.parseToJsonElement(data).jsonObject }.getOrNull() ?: continue
                        (obj["error"] as? JsonObject)?.let { err ->
                            val msg = (err["message"] as? JsonPrimitive)?.contentOrNull ?: err.toString()
                            val code = (err["code"] as? JsonPrimitive)?.intOrNull ?: 500
                            throw ApiException(code, msg, null)
                        }
                        val choice = (obj["choices"] as? JsonArray)?.firstOrNull() as? JsonObject ?: continue
                        val delta = choice["delta"] as? JsonObject
                        val text = (delta?.get("content") as? JsonPrimitive)?.contentOrNull
                        if (!text.isNullOrEmpty()) send(text)
                    }
                }
                close()
            } catch (e: Throwable) {
                close(e)
            }
        }
        awaitClose { call.cancel() }
    }

    /** Krátký dotaz bez streamu (klasifikátor, test modelu). */
    suspend fun complete(r: ChatRequest, timeoutMs: Long = 20_000): String = withContext(Dispatchers.IO) {
        val client = http.newBuilder().callTimeout(timeoutMs, TimeUnit.MILLISECONDS).build()
        client.newCall(chatRequest(r, false)).execute().use { res ->
            val txt = res.body?.string().orEmpty()
            if (!res.isSuccessful) throw ApiException(res.code, txt, res.header("Retry-After")?.trim()?.toLongOrNull())
            val obj = json.parseToJsonElement(txt).jsonObject
            val msg = obj["choices"]?.jsonArray?.firstOrNull()?.jsonObject?.get("message") as? JsonObject
            (msg?.get("content") as? JsonPrimitive)?.contentOrNull.orEmpty()
        }
    }

    private suspend fun get(url: String, p: ProviderId?, key: String?, accept: String = "application/json"): String =
        withContext(Dispatchers.IO) {
            val b = Request.Builder().url(url).header("Accept", accept)
            if (p != null && key != null) b.auth(p, key)
            http.newCall(b.build()).execute().use { res ->
                val txt = res.body?.string().orEmpty()
                if (!res.isSuccessful) throw ApiException(res.code, txt, res.header("Retry-After")?.trim()?.toLongOrNull())
                txt
            }
        }

    suspend fun getPublic(url: String, accept: String = "application/json"): String = get(url, null, null, accept)

    /** Vrátí URL, na kterou GET nakonec přesměroval (pro web záložku aktualizací). */
    suspend fun finalUrl(url: String): String = withContext(Dispatchers.IO) {
        http.newCall(Request.Builder().url(url).head().build()).execute().use { it.request.url.toString() }
    }

    suspend fun listModels(p: ProviderId, baseUrl: String, key: String): List<RemoteModel> {
        val txt = get(baseUrl.trimEnd('/') + "/models", p, key)
        val root = json.parseToJsonElement(txt).jsonObject
        val arr = (root["data"] as? JsonArray) ?: (root["models"] as? JsonArray) ?: JsonArray(emptyList())
        return arr.mapNotNull { el ->
            val o = el as? JsonObject ?: return@mapNotNull null
            val rawId = (o["id"] as? JsonPrimitive)?.contentOrNull ?: (o["name"] as? JsonPrimitive)?.contentOrNull ?: return@mapNotNull null
            val id = rawId.removePrefix("models/")
            val ctx = listOf("context_length", "context_window", "max_context_length", "inputTokenLimit")
                .firstNotNullOfOrNull { k -> (o[k] as? JsonPrimitive)?.intOrNull }
            val free = if (p == ProviderId.OPENROUTER) {
                val pr = o["pricing"] as? JsonObject
                fun zero(k: String) = (pr?.get(k) as? JsonPrimitive)?.contentOrNull
                    ?.let { runCatching { BigDecimal(it).signum() == 0 }.getOrDefault(false) } ?: false
                id.endsWith(":free") || (zero("prompt") && zero("completion"))
            } else true
            val params = (o["supported_parameters"] as? JsonArray)?.mapNotNull { (it as? JsonPrimitive)?.contentOrNull } ?: emptyList()
            RemoteModel(id, ctx, free, "reasoning" in params || "include_reasoning" in params)
        }
    }

    /** Ověří klíč bez spotřeby kvóty (seznam modelů / stav klíče). */
    suspend fun checkKey(p: ProviderId, baseUrl: String, key: String): String {
        return if (p == ProviderId.OPENROUTER) {
            val txt = get("https://openrouter.ai/api/v1/key", p, key)
            val data = runCatching { json.parseToJsonElement(txt).jsonObject["data"] as? JsonObject }.getOrNull()
            val fm = data?.get("free_model_daily_requests") as? JsonObject
            val rem = (fm?.get("remaining") as? JsonPrimitive)?.intOrNull
            val lim = (fm?.get("limit") as? JsonPrimitive)?.intOrNull
            if (rem != null && lim != null) "OK · zbývá $rem/$lim free dotazů dnes" else "OK · klíč platí"
        } else {
            val n = listModels(p, baseUrl, key).size
            "OK · $n modelů"
        }
    }

    /** Stav free kvóty OpenRouteru přímo ze serveru: (zbývá, limit). */
    suspend fun openRouterQuota(key: String): Pair<Int, Int>? = runCatching {
        val txt = get("https://openrouter.ai/api/v1/key", ProviderId.OPENROUTER, key)
        val data = json.parseToJsonElement(txt).jsonObject["data"] as? JsonObject
        val fm = data?.get("free_model_daily_requests") as? JsonObject
        val rem = (fm?.get("remaining") as? JsonPrimitive)?.intOrNull
        val lim = (fm?.get("limit") as? JsonPrimitive)?.intOrNull
        if (rem != null && lim != null) rem to lim else null
    }.getOrNull()

    /** OAuth PKCE: výměna kódu za API klíč OpenRouteru. */
    suspend fun exchangeOpenRouterCode(code: String, verifier: String): String = withContext(Dispatchers.IO) {
        val payload = buildJsonObject {
            put("code", code)
            put("code_verifier", verifier)
            put("code_challenge_method", "S256")
        }.toString()
        val req = Request.Builder().url("https://openrouter.ai/api/v1/auth/keys")
            .post(payload.toRequestBody(jsonType)).build()
        http.newCall(req).execute().use { res ->
            val txt = res.body?.string().orEmpty()
            if (!res.isSuccessful) throw ApiException(res.code, txt, null)
            (json.parseToJsonElement(txt).jsonObject["key"] as? JsonPrimitive)?.contentOrNull
                ?: throw ApiException(500, "Odpověď neobsahuje klíč", null)
        }
    }

    suspend fun postJson(url: String, body: String, headers: Map<String, String>): String = withContext(Dispatchers.IO) {
        val b = Request.Builder().url(url).post(body.toRequestBody("application/json".toMediaType()))
        headers.forEach { (k, v) -> b.header(k, v) }
        http.newCall(b.build()).execute().use { res ->
            val txt = res.body?.string().orEmpty()
            if (!res.isSuccessful) throw ApiException(res.code, txt, null)
            txt
        }
    }

    suspend fun postText(url: String, text: String, headers: Map<String, String>) = withContext(Dispatchers.IO) {
        val b = Request.Builder().url(url).post(text.toRequestBody("text/plain; charset=utf-8".toMediaType()))
        headers.forEach { (k, v) -> b.header(k, v) }
        http.newCall(b.build()).execute().use { res ->
            if (!res.isSuccessful) throw ApiException(res.code, res.body?.string().orEmpty(), null)
        }
    }
}
