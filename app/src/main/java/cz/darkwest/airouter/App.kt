package cz.darkwest.airouter

import android.app.Application
import cz.darkwest.airouter.data.AppDb
import cz.darkwest.airouter.data.BackupManager
import cz.darkwest.airouter.data.KeyRepo
import cz.darkwest.airouter.data.SettingsStore
import cz.darkwest.airouter.net.ChatClient
import cz.darkwest.airouter.report.AppLog
import cz.darkwest.airouter.report.BugReporter
import cz.darkwest.airouter.router.Catalog
import cz.darkwest.airouter.router.ChatEngine
import cz.darkwest.airouter.router.RateGuard
import cz.darkwest.airouter.update.UpdateDownloader
import cz.darkwest.airouter.update.Updater
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch

class App : Application() {
    lateinit var c: Container
        private set

    override fun onCreate() {
        super.onCreate()
        AppLog.init(this)
        c = Container(this)
        c.startup()
    }
}

/** Ruční DI – jednoduché a bez magie. */
class Container(app: Application) {
    val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    val db = AppDb.create(app)
    val settings = SettingsStore(app)
    val keys = KeyRepo(db.keyDao())
    val client = ChatClient()
    val guard = RateGuard(db.logDao(), db.limitDao())
    val catalog = Catalog(db.modelDao(), db.chainDao(), keys, client, settings)
    val engine = ChatEngine(this)
    val updater = Updater(client, settings)
    val reporter = BugReporter(client)
    val downloader = UpdateDownloader(app, scope)
    val backup = BackupManager(db, keys, settings)
    val speaker = cz.darkwest.airouter.voice.Speaker(app)
    val premium = cz.darkwest.airouter.voice.PremiumTts(app, client.http, keys, settings, scope).also { p ->
        // most: telefon čte první větu, než dorazí AI hlas; čeká na dočtení, při zrušení zastaví
        p.bridge = { list, from ->
            val st = settings.value
            speaker.rate = st.ttsRate
            speaker.pitch = st.ttsPitch
            speaker.preferredVoice = st.ttsVoice
            var done = false
            try {
                kotlinx.coroutines.coroutineScope {
                    val mirror = launch { speaker.current.collect { p.bridgeAt(it) } }
                    val wait = async { speaker.finished.first { it == "__bridge" } }
                    speaker.speak(list, from, "__bridge")
                    kotlinx.coroutines.withTimeoutOrNull(60_000) { wait.await() }
                    wait.cancel(); mirror.cancel()
                }
                done = true
            } finally {
                if (!done) speaker.stop()
            }
        }
    }
    val appContext: android.content.Context = app

    fun startup() {
        // Hands-free se po spuštění appky vždy vypne, aby nezačala nečekaně mluvit.
        if (settings.value.handsFree) settings.update { it.copy(handsFree = false) }
        downloader.cleanup()
        scope.launch {
            runCatching { db.messageDao().markInterrupted() }
            runCatching { guard.prune() }
            runCatching {
                val used = db.messageDao().allImages().flatMap { cz.darkwest.airouter.data.Images.split(it) }.toSet()
                cz.darkwest.airouter.data.Images.cleanup(appContext, used)
            }
            updater.check(false)
        }
    }
}
