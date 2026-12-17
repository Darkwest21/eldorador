package cz.darkwest.airouter.update

import cz.darkwest.airouter.BuildConfig
import cz.darkwest.airouter.data.SettingsStore
import cz.darkwest.airouter.net.ChatClient
import cz.darkwest.airouter.report.AppLog
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

@Serializable
data class GhAsset(val name: String = "", val browser_download_url: String = "", val size: Long = 0)

@Serializable
data class GhRelease(
    val tag_name: String = "",
    val name: String? = null,
    val body: String? = null,
    val html_url: String = "",
    val published_at: String? = null,
    val assets: List<GhAsset> = emptyList(),
)

data class UpdateInfo(val tag: String, val number: Int, val title: String, val notes: String, val apkUrl: String, val size: Long)

/**
 * Aktualizace z GitHub Releases – bez vlastního serveru.
 * APK se otevře v prohlížeči a nainstaluje se systémem, takže appka nepotřebuje
 * rizikové oprávnění REQUEST_INSTALL_PACKAGES (kvůli Play Protect).
 */
class Updater(private val client: ChatClient, private val settings: SettingsStore) {
    private val repo = BuildConfig.GH_REPO
    private val json = Json { ignoreUnknownKeys = true }
    private val _available = MutableStateFlow<UpdateInfo?>(null)
    val available: StateFlow<UpdateInfo?> = _available
    val current: Int = BuildConfig.VERSION_CODE

    private fun num(tag: String) = Regex("""(\d+)\s*$""").find(tag)?.groupValues?.get(1)?.toIntOrNull() ?: 0

    private fun toInfo(r: GhRelease): UpdateInfo {
        val apk = r.assets.firstOrNull { it.name.endsWith(".apk", true) }
        return UpdateInfo(
            tag = r.tag_name, number = num(r.tag_name), title = r.name ?: r.tag_name, notes = r.body.orEmpty(),
            apkUrl = apk?.browser_download_url ?: "https://github.com/$repo/releases/download/${r.tag_name}/eldorador.apk",
            size = apk?.size ?: 0,
        )
    }

    /** @return dostupná novější verze, nebo null. */
    suspend fun check(force: Boolean): Result<UpdateInfo?> = runCatching {
        if (!force && System.currentTimeMillis() - settings.value.lastUpdateCheck < 3 * 3600_000L) return@runCatching _available.value
        val info = try {
            toInfo(json.decodeFromString(GhRelease.serializer(),
                client.getPublic("https://api.github.com/repos/$repo/releases/latest", "application/vnd.github+json")))
        } catch (e: Exception) {
            // Záloha při vyčerpání limitu GitHub API: zjistíme tag z přesměrování stránky.
            val url = client.finalUrl("https://github.com/$repo/releases/latest")
            val tag = Regex("""/tag/([^/?#]+)""").find(url)?.groupValues?.get(1) ?: throw e
            UpdateInfo(tag, num(tag), tag, "", "https://github.com/$repo/releases/download/$tag/eldorador.apk", 0)
        }
        settings.update { it.copy(lastUpdateCheck = System.currentTimeMillis()) }
        val newer = info.takeIf { it.number > current }
        _available.value = newer
        AppLog.d("update", "nejnovější ${info.tag}, moje $current")
        newer
    }

    suspend fun history(): List<GhRelease> = json.decodeFromString(
        kotlinx.serialization.builtins.ListSerializer(GhRelease.serializer()),
        client.getPublic("https://api.github.com/repos/$repo/releases?per_page=20", "application/vnd.github+json"),
    )
}
