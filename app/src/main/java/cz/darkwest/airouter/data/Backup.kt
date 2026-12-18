package cz.darkwest.airouter.data

import android.util.Base64
import cz.darkwest.airouter.core.ProviderId
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

@Serializable data class BkKey(val provider: String, val label: String, val key: String, val enabled: Boolean)
@Serializable data class BkChain(val category: String, val position: Int, val provider: String, val modelId: String)
@Serializable data class BkLimit(val provider: String, val rpm: Int, val rpd: Int)
@Serializable data class BkModel(val provider: String, val modelId: String, val contextLength: Int)
@Serializable data class BkConv(val id: Long, val title: String, val createdAt: Long, val updatedAt: Long)
@Serializable data class BkMsg(
    val convId: Long, val role: String, val content: String, val createdAt: Long,
    val provider: String? = null, val model: String? = null, val latencyMs: Long? = null,
    val fallbackFrom: String? = null, val status: String = MsgStatus.OK, val error: String? = null,
    val compareGroup: Long? = null, val selected: Boolean = true, val category: String? = null, val oldId: Long = 0,
)
@Serializable data class BkData(
    val v: Int = 1,
    val createdAt: Long,
    val keys: List<BkKey>,
    val settings: AppSettings,
    val chains: List<BkChain>,
    val limits: List<BkLimit>,
    val customModels: List<BkModel>,
    val conversations: List<BkConv>,
    val messages: List<BkMsg>,
)
@Serializable data class BkFile(val app: String = "eldorador", val v: Int = 1, val salt: String, val iv: String, val data: String)

/**
 * Šifrovaná záloha: klíče, nastavení, řetězce, limity, vlastní modely a vlákna.
 * Šifruje se heslem (PBKDF2 + AES-256-GCM) – bez hesla je soubor k ničemu.
 */
class BackupManager(private val db: AppDb, private val keys: KeyRepo, private val settings: SettingsStore) {
    private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true }
    private val iter = 120_000

    private fun derive(password: String, salt: ByteArray): SecretKeySpec {
        val f = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
        val k = f.generateSecret(PBEKeySpec(password.toCharArray(), salt, iter, 256)).encoded
        return SecretKeySpec(k, "AES")
    }

    private fun b64(b: ByteArray) = Base64.encodeToString(b, Base64.NO_WRAP)
    private fun unb64(s: String) = Base64.decode(s, Base64.NO_WRAP)

    suspend fun export(password: String): ByteArray {
        val ks = db.keyDao().list().mapNotNull { k -> keys.secret(k)?.let { BkKey(k.provider, k.label, it, k.enabled) } }
        val convs = db.conversationDao().list()
        val data = BkData(
            createdAt = System.currentTimeMillis(),
            keys = ks,
            settings = settings.value.copy(oauthVerifier = ""),
            chains = db.chainDao().list().map { BkChain(it.category, it.position, it.provider, it.modelId) },
            limits = db.limitDao().list().map { BkLimit(it.provider, it.rpm, it.rpd) },
            customModels = db.modelDao().list().filter { it.custom }.map { BkModel(it.provider, it.modelId, it.contextLength) },
            conversations = convs.map { BkConv(it.id, it.title, it.createdAt, it.updatedAt) },
            messages = db.messageDao().listAll().map {
                BkMsg(it.convId, it.role, it.content, it.createdAt, it.provider, it.model, it.latencyMs, it.fallbackFrom,
                    if (it.status == MsgStatus.STREAMING) MsgStatus.PARTIAL else it.status, it.error, it.compareGroup, it.selected, it.category, it.id)
            },
        )
        val salt = ByteArray(16).also { SecureRandom().nextBytes(it) }
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, derive(password, salt))
        val ct = c.doFinal(json.encodeToString(BkData.serializer(), data).toByteArray(Charsets.UTF_8))
        return json.encodeToString(BkFile.serializer(), BkFile(salt = b64(salt), iv = b64(c.iv), data = b64(ct))).toByteArray(Charsets.UTF_8)
    }

    /** @return krátké shrnutí obnovy. Vyhodí výjimku při špatném hesle nebo vadném souboru. */
    suspend fun import(bytes: ByteArray, password: String): String {
        val f = json.decodeFromString(BkFile.serializer(), String(bytes, Charsets.UTF_8))
        require(f.app == "eldorador") { "Tohle není záloha Eldoradoru" }
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, derive(password, unb64(f.salt)), GCMParameterSpec(128, unb64(f.iv)))
        val plain = try { c.doFinal(unb64(f.data)) } catch (e: Exception) { throw IllegalArgumentException("Špatné heslo") }
        val d = json.decodeFromString(BkData.serializer(), String(plain, Charsets.UTF_8))

        // klíče – přeskočí ty, které už v appce jsou
        val existing = db.keyDao().list().mapNotNull { keys.secret(it) }.toSet()
        var addedKeys = 0
        for (k in d.keys) {
            if (k.key in existing) continue
            val p = ProviderId.of(k.provider)
            if (p == null) {
                if (k.provider.startsWith("TTS_") || k.provider.startsWith("WEB_")) { keys.setNamed(k.provider, k.label, k.key); addedKeys++ }
                continue
            }
            val id = keys.add(p, k.label, k.key)
            if (!k.enabled) keys.setEnabled(id, false)
            addedKeys++
        }
        val cur = settings.value
        settings.update { d.settings.copy(lastConv = cur.lastConv, oauthVerifier = "", lastUpdateCheck = cur.lastUpdateCheck) }
        d.customModels.forEach {
            db.modelDao().upsert(listOf(ModelEntity(it.provider, it.modelId, it.contextLength, free = true, supportsReasoning = false,
                custom = true, fetchedAt = System.currentTimeMillis())))
        }
        d.chains.groupBy { it.category }.forEach { (cat, l) ->
            db.chainDao().replace(cat, l.sortedBy { it.position }.map { ChainEntity(category = cat, position = it.position, provider = it.provider, modelId = it.modelId) })
        }
        d.limits.forEach { db.limitDao().upsert(LimitEntity(it.provider, it.rpm, it.rpd)) }
        // vlákna se přidají jako nová (nic stávajícího se nepřepíše)
        val idMap = HashMap<Long, Long>()
        for (cv in d.conversations) {
            idMap[cv.id] = db.conversationDao().insert(ConversationEntity(title = cv.title, createdAt = cv.createdAt, updatedAt = cv.updatedAt))
        }
        val msgMap = HashMap<Long, Long>()
        for (m in d.messages) {
            val conv = idMap[m.convId] ?: continue
            val newId = db.messageDao().insert(MessageEntity(convId = conv, role = m.role, content = m.content, createdAt = m.createdAt,
                provider = m.provider, model = m.model, latencyMs = m.latencyMs, fallbackFrom = m.fallbackFrom, status = m.status,
                error = m.error, compareGroup = m.compareGroup?.let { msgMap[it] }, selected = m.selected, category = m.category))
            msgMap[m.oldId] = newId
        }
        return "Obnoveno: $addedKeys klíčů, ${d.conversations.size} vláken, nastavení a řetězce"
    }
}
