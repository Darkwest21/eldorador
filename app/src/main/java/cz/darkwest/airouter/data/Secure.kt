package cz.darkwest.airouter.data

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import cz.darkwest.airouter.core.ProviderId
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Šifrování API klíčů klíčem z Android Keystore (AES-256-GCM).
 * Klíč z Keystore nikdy neopustí telefon a nezálohuje se – proto je záloha aplikace vypnutá.
 */
object Crypto {
    private const val ALIAS = "airouter_api_keys"
    private const val TRANSFORM = "AES/GCM/NoPadding"

    private fun key(): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (ks.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        val gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        gen.init(
            KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build()
        )
        return gen.generateKey()
    }

    fun encrypt(plain: String): Pair<String, String> {
        val c = Cipher.getInstance(TRANSFORM)
        c.init(Cipher.ENCRYPT_MODE, key())
        val ct = c.doFinal(plain.toByteArray(Charsets.UTF_8))
        return b64(ct) to b64(c.iv)
    }

    fun decrypt(cipherText: String, iv: String): String? = try {
        val c = Cipher.getInstance(TRANSFORM)
        c.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, unb64(iv)))
        String(c.doFinal(unb64(cipherText)), Charsets.UTF_8)
    } catch (e: Exception) {
        null
    }

    private fun b64(b: ByteArray) = Base64.encodeToString(b, Base64.NO_WRAP)
    private fun unb64(s: String) = Base64.decode(s, Base64.NO_WRAP)
}

class KeyRepo(private val dao: KeyDao) {
    val all: Flow<List<ApiKeyEntity>> = dao.all()

    suspend fun add(p: ProviderId, label: String, raw: String): Long {
        val (ct, iv) = Crypto.encrypt(raw.trim())
        return dao.insert(ApiKeyEntity(provider = p.name, label = label.ifBlank { p.title }, cipher = ct, iv = iv))
    }

    suspend fun secret(k: ApiKeyEntity): String? = Crypto.decrypt(k.cipher, k.iv)

    /** Klíče, které nepatří chatovacím službám (např. hlasy TTS_AZURE, TTS_ELEVEN). Vždy jen jeden na jméno. */
    suspend fun setNamed(name: String, label: String, raw: String) {
        dao.byProvider(name).forEach { dao.delete(it.id) }
        if (raw.isBlank()) return
        val (ct, iv) = Crypto.encrypt(raw.trim())
        dao.insert(ApiKeyEntity(provider = name, label = label, cipher = ct, iv = iv))
    }

    suspend fun secretByName(name: String): String? =
        dao.byProvider(name).firstOrNull { it.enabled }?.let { secret(it) }

    /** Zapnuté klíče poskytovatele, které jdou dešifrovat. */
    suspend fun usable(p: ProviderId): List<Pair<ApiKeyEntity, String>> =
        dao.byProvider(p.name).filter { it.enabled }.mapNotNull { k -> secret(k)?.let { k to it } }

    suspend fun providersWithKeys(): Set<ProviderId> =
        dao.list().filter { it.enabled }.mapNotNull { ProviderId.of(it.provider) }.toSet()

    suspend fun get(id: Long) = dao.get(id)
    suspend fun setStatus(id: Long, status: String) = dao.setStatus(id, status, System.currentTimeMillis())
    suspend fun setEnabled(id: Long, enabled: Boolean) = dao.setEnabled(id, enabled)
    suspend fun delete(id: Long) = dao.delete(id)
}

@Serializable
data class AppSettings(
    val mode: String = "AUTO",
    val manualProvider: String = "",
    val manualModel: String = "",
    val temperature: Float = 0.7f,
    val maxTokens: Int = 2048,
    val reasoning: String = "off",
    val preset: String = "NONE",
    val customSystem: String = "",
    val llmClassifier: Boolean = false,
    val cmpA: String = "",
    val cmpB: String = "",
    val customBaseUrl: String = "",
    val lastUpdateCheck: Long = 0,
    val skipUpdate: Int = 0,
    val oauthVerifier: String = "",
    val lastConv: Long = 0,
    val readerScale: Float = 1.3f,
    val readerSpeed: Float = 40f,
    val ttsRate: Float = 1.0f,
    val ttsPitch: Float = 1.0f,
    val ttsVoice: String = "",
    val handsFree: Boolean = false,
    val ttsEngine: String = "auto",
    val geminiVoice: String = "Charon",
    val geminiTtsModel: String = "",
    val azureRegion: String = "westeurope",
    val azureVoice: String = "cs-CZ-AntoninNeural",
    val elevenVoice: String = "",
    val instantVoice: Boolean = true,
    val webMode: String = "AUTO",
    val globalRules: String = Rules.DEFAULT,
    val modelRules: Map<String, String> = emptyMap(),
)

/** Vlastní pravidla pro AI – globální a pro jednotlivé modely (klíč „PROVIDER/modelId“). */
object Rules {
    const val DEFAULT = "Odpovídej česky, stručně, jasně a přehledně.\n" +
        "Fakta si ověřuj. Co nevíš jistě, označ jako (neověřeno).\n" +
        "Když něco nevíš, řekni to – nic si nevymýšlej."
    val quick = listOf(
        "Stručně" to "Odpovídej stručně, bez zbytečné vaty.",
        "Přehledně" to "Piš přehledně – krátké body, nejdůležitější nahoře.",
        "Česky" to "Odpovídej vždy česky.",
        "Ověřuj" to "Fakta si ověřuj a nepiš nic, čím si nejsi jistý, jako jistotu.",
        "Neověřené" to "Co nemáš ověřené, označ jako (neověřeno).",
        "Nevymýšlej" to "Když něco nevíš, napiš to – nic si nevymýšlej.",
        "Lepší nápad" to "Když znáš lepší nebo jednodušší řešení, navrhni ho.",
        "Bez omáčky" to "Žádné úvody ani shrnutí na konci, rovnou k věci.",
    )
    fun key(provider: String, model: String) = "$provider/$model"
}

class SettingsStore(ctx: Context) {
    private val sp = ctx.getSharedPreferences("settings", Context.MODE_PRIVATE)
    private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true }
    private val state = MutableStateFlow(load())
    val flow: StateFlow<AppSettings> = state
    val value: AppSettings get() = state.value

    @Synchronized
    fun update(f: (AppSettings) -> AppSettings) {
        val n = f(state.value)
        state.value = n
        sp.edit().putString("s", json.encodeToString(AppSettings.serializer(), n)).apply()
    }

    private fun load(): AppSettings =
        sp.getString("s", null)?.let { runCatching { json.decodeFromString(AppSettings.serializer(), it) }.getOrNull() }
            ?: AppSettings()
}
