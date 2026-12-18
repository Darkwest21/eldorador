package cz.darkwest.airouter.ui

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import cz.darkwest.airouter.BuildConfig
import cz.darkwest.airouter.core.Category
import cz.darkwest.airouter.core.KeyInfo
import cz.darkwest.airouter.core.Mode
import cz.darkwest.airouter.core.Presets
import cz.darkwest.airouter.core.ProviderId
import cz.darkwest.airouter.data.ModelEntity
import cz.darkwest.airouter.router.Level
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

@Composable
private fun ScrollPage(content: @Composable () -> Unit) {
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp, vertical = 4.dp)) {
        content()
        Spacer(Modifier.height(32.dp))
    }
}

@Composable
private fun TabHeader(title: String) {
    Text(
        title.uppercase(), color = Hud.Cyan, fontSize = 20.sp, fontWeight = FontWeight.Bold, letterSpacing = 3.sp,
        modifier = Modifier.padding(start = 16.dp, top = 14.dp, bottom = 4.dp),
    )
}

// =====================================================================================  ROUTER

@Composable
fun RouterScreen(vm: AppViewModel) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val chains by vm.chains.collectAsStateWithLifecycle()
    val models by vm.models.collectAsStateWithLifecycle()
    var picker by remember { mutableStateOf<((ModelEntity) -> Unit)?>(null) }
    val mode = Mode.entries.firstOrNull { it.name == s.mode } ?: Mode.AUTO

    Column(Modifier.fillMaxSize()) {
        TabHeader("Router")
        ScrollPage {
            SectionTitle("Režim")
            Segmented(Mode.entries.map { it to it.label }, mode, { vm.setMode(it) })
            Spacer(Modifier.height(6.dp))
            Dim(
                when (mode) {
                    Mode.AUTO -> "Router podle textu vybere kategorii a jede jejím řetězcem. Při limitu nebo chybě potichu přeskočí na dalšího."
                    Mode.MANUAL -> "Vždy se zkusí vybraný model. Když selže, pokračuje řetězcem podle kategorie dotazu."
                    Mode.COMPARE -> "Jeden dotaz pošle dvěma modelům najednou. Lepší odpověď si vybereš jako hlavní."
                }
            )

            if (mode == Mode.MANUAL) {
                SectionTitle("Manuální model")
                ModelSelectButton(s.manualProvider, s.manualModel) {
                    picker = { m -> vm.updateSettings { st -> st.copy(manualProvider = m.provider, manualModel = m.modelId) } }
                }
            }
            if (mode == Mode.COMPARE) {
                SectionTitle("Model A")
                ModelSelectButton(s.cmpA.substringBefore('|', ""), s.cmpA.substringAfter('|', "")) {
                    picker = { m -> vm.updateSettings { st -> st.copy(cmpA = "${m.provider}|${m.modelId}") } }
                }
                SectionTitle("Model B")
                ModelSelectButton(s.cmpB.substringBefore('|', ""), s.cmpB.substringAfter('|', "")) {
                    picker = { m -> vm.updateSettings { st -> st.copy(cmpB = "${m.provider}|${m.modelId}") } }
                }
            }

            SectionTitle("Parametry")
            HudSlider("Temperature", "%.2f".format(s.temperature), s.temperature, 0f..1.5f) { v ->
                vm.updateSettings { it.copy(temperature = (v * 20).roundToInt() / 20f) }
            }
            HudSlider("Max tokenů", s.maxTokens.toString(), s.maxTokens.toFloat(), 256f..8192f) { v ->
                vm.updateSettings { it.copy(maxTokens = ((v / 256).roundToInt() * 256).coerceIn(256, 8192)) }
            }
            Text("Reasoning / Thinking", color = Hud.Text, fontSize = 15.sp)
            Spacer(Modifier.height(6.dp))
            Segmented(listOf("off" to "Vyp", "low" to "Nízký", "medium" to "Střední", "high" to "Vysoký"), s.reasoning, { r ->
                vm.updateSettings { it.copy(reasoning = r) }
            })
            Spacer(Modifier.height(4.dp))
            Dim("Když model reasoning neumí a API ho odmítne, appka dotaz automaticky zopakuje bez něj.")

            SectionTitle("System prompt")
            Segmented(Presets.all.take(3).map { it.id to it.label }, s.preset, { p -> vm.updateSettings { it.copy(preset = p) } })
            Spacer(Modifier.height(6.dp))
            Segmented(Presets.all.drop(3).map { it.id to it.label }, s.preset, { p -> vm.updateSettings { it.copy(preset = p) } })
            Spacer(Modifier.height(6.dp))
            if (s.preset == "CUSTOM") {
                HudField(s.customSystem, { t -> vm.updateSettings { it.copy(customSystem = t) } }, "Vlastní instrukce pro model…",
                    singleLine = false, minLines = 3)
            } else if (Presets.byId(s.preset).prompt.isNotBlank()) Dim(Presets.byId(s.preset).prompt)

            SectionTitle("Chytrá klasifikace")
            HudSwitchRow(
                "Klasifikace přes AI", "Před dotazem se zeptá nejrychlejšího modelu na kategorii (max 3,5 s). Přesnější, ale spotřebuje 1 dotaz z kvóty navíc. Vypnuté = okamžitá lokální pravidla.",
                s.llmClassifier,
            ) { on -> vm.updateSettings { it.copy(llmClassifier = on) } }

            Row(Modifier.fillMaxWidth().padding(top = 18.dp, bottom = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                HudLabel("◢ ŘETĚZCE FALLBACKU", Hud.CyanDim, 12, Modifier.weight(1f))
                HudButton("Auto sestavit", { vm.autoBuild() }, color = Hud.CyanDim)
            }
            Dim("Pořadí = priorita. Router zkouší odshora, kandidáti u limitu jdou automaticky na konec.")
            Category.entries.forEach { cat ->
                val list = chains.filter { it.category == cat.name }
                Spacer(Modifier.height(10.dp))
                Panel {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text("${cat.label.uppercase()}  ·  ${cat.short}", color = Hud.Cyan, fontWeight = FontWeight.Bold, fontSize = 14.sp, letterSpacing = 1.sp, modifier = Modifier.weight(1f))
                        Box(Modifier.size(40.dp).clickable { picker = { m -> vm.addChain(cat, m) } }, contentAlignment = Alignment.Center) {
                            Text("+", color = Hud.Cyan, fontSize = 22.sp)
                        }
                    }
                    if (list.isEmpty()) Dim("Prázdný – klepni na +")
                    list.forEachIndexed { i, e ->
                        Row(Modifier.fillMaxWidth().padding(vertical = 2.dp), verticalAlignment = Alignment.CenterVertically) {
                            HudLabel("${i + 1}.", Hud.Muted, 11, Modifier.width(22.dp))
                            Column(Modifier.weight(1f)) {
                                Text(e.modelId, color = Hud.Text, fontSize = 13.sp, fontFamily = Hud.Mono, maxLines = 1)
                                HudLabel(ProviderId.of(e.provider)?.title ?: e.provider, Hud.TextDim, 10)
                            }
                            MiniBtn("▲") { vm.moveChain(cat, i, -1) }
                            MiniBtn("▼") { vm.moveChain(cat, i, 1) }
                            MiniBtn("✕", Hud.Red) { vm.removeChain(cat, i) }
                        }
                    }
                }
            }
        }
    }
    picker?.let { onPick ->
        ModelPicker(models, onDismiss = { picker = null }) { m -> onPick(m); picker = null }
    }
}

@Composable
private fun MiniBtn(t: String, color: androidx.compose.ui.graphics.Color = Hud.CyanDim, onClick: () -> Unit) {
    Box(Modifier.size(38.dp).clickable(onClick = onClick), contentAlignment = Alignment.Center) {
        Text(t, color = color, fontSize = 14.sp)
    }
}

@Composable
private fun ModelSelectButton(provider: String, model: String, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().hudFrame().clickable(onClick = onClick).padding(14.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            Text(model.ifBlank { "Vyber model…" }, color = Hud.Text, fontFamily = Hud.Mono, fontSize = 14.sp)
            if (provider.isNotBlank()) HudLabel(ProviderId.of(provider)?.title ?: provider, Hud.TextDim, 10)
        }
        Text("›", color = Hud.Cyan, fontSize = 22.sp)
    }
}

@Composable
fun ModelPicker(models: List<ModelEntity>, onDismiss: () -> Unit, onPick: (ModelEntity) -> Unit) {
    var q by remember { mutableStateOf("") }
    val list = models.filter { !it.hidden && (q.isBlank() || it.modelId.contains(q, true) || it.provider.contains(q, true)) }
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = Hud.Bg,
        title = { Text("VYBER MODEL", color = Hud.Cyan, letterSpacing = 2.sp, fontWeight = FontWeight.Bold) },
        text = {
            Column {
                HudField(q, { q = it }, "Hledat…")
                Spacer(Modifier.height(8.dp))
                if (models.isEmpty()) Dim("Katalog je prázdný. Přidej klíč a načti modely v Nastavení → Katalog modelů.")
                LazyColumn(Modifier.heightIn(max = 420.dp)) {
                    items(list, key = { "${it.provider}|${it.modelId}" }) { m ->
                        Column(Modifier.fillMaxWidth().clickable { onPick(m) }.padding(vertical = 10.dp)) {
                            Text(m.modelId, color = Hud.Text, fontFamily = Hud.Mono, fontSize = 13.sp)
                            HudLabel("${ProviderId.of(m.provider)?.title ?: m.provider} · ${ctxLabel(m.contextLength)}${if (m.supportsReasoning) " · reasoning" else ""}", Hud.TextDim, 10)
                        }
                    }
                }
            }
        },
        confirmButton = { TextButton(onClick = onDismiss) { Text("ZAVŘÍT", color = Hud.Cyan) } },
    )
}

fun ctxLabel(n: Int) = when {
    n >= 1_000_000 -> "${n / 1_000_000}M ctx"
    n >= 1000 -> "${n / 1000}k ctx"
    else -> "$n ctx"
}

// =====================================================================================  LIMITY

@Composable
fun LimitsScreen(vm: AppViewModel) {
    val usage by vm.usage.collectAsStateWithLifecycle()
    val keys by vm.keys.collectAsStateWithLifecycle()
    val orQuota by vm.orQuota.collectAsStateWithLifecycle()
    val withKeys = keys.mapNotNull { ProviderId.of(it.provider) }.toSet()
    val fmt = remember { SimpleDateFormat("d.M. HH:mm", Locale.getDefault()) }

    Column(Modifier.fillMaxSize()) {
        TabHeader("Limity")
        ScrollPage {
            Dim("Appka si sama počítá odeslané dotazy a hlídá limity, aby se předešlo chybám 429. Free limity se liší a mění – nastav si je podle svého účtu (0 = bez denního limitu).")
            if (withKeys.isEmpty()) {
                Spacer(Modifier.height(12.dp))
                HudButton("Přidat API klíč", { vm.go(Screen.KEYS) }, filled = true, modifier = Modifier.fillMaxWidth())
            }
            usage.filter { it.provider in withKeys }.forEach { u ->
                Spacer(Modifier.height(12.dp))
                Panel {
                    val col = Hud.level(u.level)
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(u.provider.title.uppercase(), color = Hud.Cyan, fontWeight = FontWeight.Bold, letterSpacing = 2.sp, modifier = Modifier.weight(1f))
                        HudChip(
                            when (u.level) { Level.OK -> "DOSTATEK"; Level.NEAR -> "BLÍZKO LIMITU"; Level.FULL -> "LIMIT" },
                            col, active = true,
                        )
                    }
                    Spacer(Modifier.height(10.dp))
                    HudLabel("ZA MINUTU  ${u.rpmUsed} / ${u.rpm}", Hud.TextDim, 11)
                    Bar(u.rpmUsed / u.rpm.coerceAtLeast(1).toFloat(), col, Modifier.padding(vertical = 4.dp))
                    HudLabel("DNES  ${u.rpdUsed} / ${if (u.rpd > 0) u.rpd else "∞"}   ·   ~${u.tokensToday / 1000}k tokenů", Hud.TextDim, 11)
                    if (u.rpd > 0) Bar(u.rpdUsed / u.rpd.toFloat(), col, Modifier.padding(vertical = 4.dp))
                    HudLabel("Reset: ${fmt.format(Date(u.resetAt))}", Hud.Muted, 10)
                    if (u.cooldownUntil > System.currentTimeMillis()) HudLabel("Pauza po 429 do ${fmt.format(Date(u.cooldownUntil))}", Hud.Red, 10)
                    Spacer(Modifier.height(6.dp))
                    Dim(u.provider.note)
                    if (u.provider == ProviderId.OPENROUTER) {
                        Spacer(Modifier.height(8.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            HudButton("Načíst ze serveru", { vm.loadOrQuota() }, color = Hud.CyanDim)
                            Spacer(Modifier.width(10.dp))
                            orQuota?.let { (rem, lim) -> HudLabel("Zbývá $rem / $lim", Hud.Green, 12) }
                        }
                    }
                    Spacer(Modifier.height(10.dp))
                    LimitEditor(u.provider, u.rpm, u.rpd) { a, b -> vm.setLimit(u.provider, a, b) }
                }
            }
        }
    }
}

@Composable
private fun LimitEditor(p: ProviderId, rpm: Int, rpd: Int, onSave: (Int, Int) -> Unit) {
    var a by remember(p, rpm) { mutableStateOf(rpm.toString()) }
    var b by remember(p, rpd) { mutableStateOf(rpd.toString()) }
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Column(Modifier.weight(1f)) { HudLabel("RPM", Hud.Muted, 10); HudField(a, { a = it.filter(Char::isDigit) }, "30", number = true) }
        Column(Modifier.weight(1f)) { HudLabel("RPD", Hud.Muted, 10); HudField(b, { b = it.filter(Char::isDigit) }, "1000", number = true) }
        Column { Spacer(Modifier.height(14.dp)); HudButton("Uložit", { onSave(a.toIntOrNull() ?: rpm, b.toIntOrNull() ?: rpd) }) }
    }
}

// =====================================================================================  NASTAVENÍ

@Composable
fun SettingsScreen(vm: AppViewModel) {
    val keys by vm.keys.collectAsStateWithLifecycle()
    val models by vm.models.collectAsStateWithLifecycle()
    val update by vm.update.collectAsStateWithLifecycle()
    val updStatus by vm.updStatus.collectAsStateWithLifecycle()
    val ctx = LocalContext.current
    var confirmDelete by remember { mutableStateOf(false) }
    var backupMode by remember { mutableStateOf<String?>(null) }
    var pass1 by remember { mutableStateOf("") }
    var pass2 by remember { mutableStateOf("") }
    var pendingPass by remember { mutableStateOf("") }
    val exportLauncher = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/octet-stream")) { uri ->
        if (uri != null) vm.exportBackup(uri, pendingPass)
        pendingPass = ""
    }
    val importLauncher = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        if (uri != null) vm.importBackup(uri, pendingPass)
        pendingPass = ""
    }
    Column(Modifier.fillMaxSize()) {
        SubHeader("Nastavení", { vm.go(Screen.CHAT) })
        ScrollPage {
            MenuRow("API klíče", "${keys.count { it.enabled }} aktivních · šifrováno v telefonu") { vm.go(Screen.KEYS) }
            MenuRow("Katalog modelů", "${models.count { !it.hidden }} free modelů") { vm.go(Screen.MODELS) }
            MenuRow("Vlákna", "Historie konverzací") { vm.go(Screen.HISTORY) }

            SectionTitle("Aktualizace")
            Panel {
                Text("Verze ${BuildConfig.VERSION_NAME}", color = Hud.Text, fontSize = 15.sp)
                if (update != null) {
                    Text("Je k dispozici ${update?.tag}", color = Hud.Green, fontSize = 13.sp)
                    Spacer(Modifier.height(8.dp))
                    HudButton("Stáhnout ${update?.tag}", { vm.downloadUpdate(ctx) }, color = Hud.Green, filled = true, modifier = Modifier.fillMaxWidth())
                }
                updStatus?.let { Dim(it) }
                Spacer(Modifier.height(10.dp))
                val cdUntil by vm.checkCooldownUntil.collectAsStateWithLifecycle()
                val left = rememberSecondsLeft(cdUntil)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    HudButton(if (left > 0) "Znovu za $left s" else "Zkontrolovat", { vm.checkUpdate() }, filled = left == 0, enabled = left == 0)
                    HudButton("Co je nového", { vm.go(Screen.CHANGELOG) }, color = Hud.CyanDim)
                }
                val cs by vm.checkState.collectAsStateWithLifecycle()
                val res by vm.checkResult.collectAsStateWithLifecycle()
                val prog by animateFloatAsState(
                    when (cs) { 1 -> 0.85f; 2 -> 1f; else -> 0f },
                    tween(if (cs == 1) 1400 else 250), label = "upd",
                )
                if (cs != 0) {
                    Spacer(Modifier.height(10.dp))
                    LinearProgressIndicator(
                        progress = { prog },
                        modifier = Modifier.fillMaxWidth().height(4.dp).glow(Hud.Yellow, 6.dp),
                        color = Hud.Yellow, trackColor = Hud.Yellow.copy(alpha = 0.15f),
                    )
                }
                res?.let { Spacer(Modifier.height(6.dp)); Text(it, color = if (it.startsWith("Kontrola")) Hud.Red else Hud.Yellow, fontSize = 13.sp) }
                Spacer(Modifier.height(6.dp))
                Dim("Nové verze se stahují z GitHubu do Stažených a po instalaci se instalační soubor sám smaže.")
            }

            SectionTitle("Čtení nahlas")
            Panel {
                Dim("Přehrávač se otevře tlačítkem 🔊 NAHLAS pod každou odpovědí v chatu. Tady si nastavíš hlas a rychlost.")
                Spacer(Modifier.height(8.dp))
                val st by vm.settings.collectAsStateWithLifecycle()
                HudSlider("Rychlost hlasu", "%.1f×".format(st.ttsRate), st.ttsRate, 0.5f..2.0f) { v ->
                    vm.updateSettings { it.copy(ttsRate = (v * 10).roundToInt() / 10f) }
                }
                LaunchedEffect(Unit) { vm.refreshVoices() }
                VoicePanel(vm)
            }

            SectionTitle("Záloha")
            Panel {
                Dim("Šifrovaná záloha klíčů, nastavení, řetězců a vláken do souboru (třeba na Disk). Bez hesla je k ničemu – heslo si dobře zapamatuj, obnovit ho nejde.")
                Spacer(Modifier.height(10.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    HudButton("Zálohovat", { backupMode = "export" }, filled = true, modifier = Modifier.weight(1f))
                    HudButton("Obnovit", { backupMode = "import" }, color = Hud.CyanDim, modifier = Modifier.weight(1f))
                }
            }

            SectionTitle("Podpora")
            MenuRow("Nahlásit chybu", "Text se dá zkopírovat nebo poslat vývojáři") { vm.go(Screen.REPORT) }

            SectionTitle("Soukromí")
            Dim("Klíče jsou zašifrované klíčem z Android Keystore a nikam se neposílají, jen v hlavičce dotazu danému API. Automatická záloha Androidu je vypnutá – použij šifrovanou zálohu výše. Free tiery mohou dotazy používat ke zlepšování modelů – hesla a data zákazníků do chatu nepiš.")
            Spacer(Modifier.height(12.dp))
            HudButton("Smazat všechna vlákna", { confirmDelete = true }, color = Hud.Red, modifier = Modifier.fillMaxWidth())
        }
    }
    backupMode?.let { mode ->
        val exp = mode == "export"
        AlertDialog(
            onDismissRequest = { backupMode = null; pass1 = ""; pass2 = "" },
            containerColor = Hud.Bg,
            title = { Text(if (exp) "Heslo k záloze" else "Heslo ze zálohy", color = Hud.Cyan) },
            text = {
                Column {
                    Dim(if (exp) "Zvol heslo aspoň 8 znaků. Bez něj zálohu nikdo neotevře – ani ty." else "Zadej heslo, kterým jsi zálohu zašifroval. Pak vyber soubor.")
                    Spacer(Modifier.height(8.dp))
                    HudField(pass1, { pass1 = it }, "Heslo", password = true)
                    if (exp) { Spacer(Modifier.height(6.dp)); HudField(pass2, { pass2 = it }, "Heslo znovu", password = true) }
                }
            },
            confirmButton = {
                TextButton(onClick = {
                    when {
                        exp && pass1.length < 8 -> vm.toast("Heslo musí mít aspoň 8 znaků")
                        exp && pass1 != pass2 -> vm.toast("Hesla se neshodují")
                        pass1.isEmpty() -> vm.toast("Zadej heslo")
                        else -> {
                            pendingPass = pass1
                            backupMode = null; pass1 = ""; pass2 = ""
                            val stamp = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
                            if (exp) exportLauncher.launch("eldorador-zaloha-$stamp.eldo")
                            else importLauncher.launch(arrayOf("*/*"))
                        }
                    }
                }) { Text(if (exp) "VYBRAT KAM ULOŽIT" else "VYBRAT SOUBOR", color = Hud.Cyan) }
            },
            dismissButton = { TextButton(onClick = { backupMode = null; pass1 = ""; pass2 = "" }) { Text("ZPĚT", color = Hud.Muted) } },
        )
    }
    if (confirmDelete) {
        AlertDialog(
            onDismissRequest = { confirmDelete = false },
            containerColor = Hud.Bg,
            title = { Text("Smazat všechna vlákna?", color = Hud.Red) },
            text = { Dim("Smaže všechny konverzace. Klíče a nastavení zůstanou. Nejde to vrátit.") },
            confirmButton = { TextButton(onClick = { vm.deleteAll(); confirmDelete = false }) { Text("SMAZAT", color = Hud.Red) } },
            dismissButton = { TextButton(onClick = { confirmDelete = false }) { Text("ZPĚT", color = Hud.Cyan) } },
        )
    }
}

@Composable
private fun MenuRow(title: String, sub: String, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().padding(vertical = 5.dp).hudFrame(corners = null).clickable(onClick = onClick).padding(14.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            Text(title, color = Hud.Text, fontSize = 16.sp)
            Dim(sub)
        }
        Text("›", color = Hud.Cyan, fontSize = 22.sp)
    }
}

// =====================================================================================  KLÍČE

@Composable
fun KeysScreen(vm: AppViewModel) {
    val keys by vm.keys.collectAsStateWithLifecycle()
    val s by vm.settings.collectAsStateWithLifecycle()
    val ctx = LocalContext.current
    val clip = LocalClipboardManager.current
    var open by rememberSaveable { mutableStateOf<String?>(null) }

    Column(Modifier.fillMaxSize()) {
        SubHeader("API klíče", { vm.go(Screen.SETTINGS) })
        ScrollPage {
            Panel {
                Text("K čemu jsou API klíče", color = Hud.Cyan, fontWeight = FontWeight.Bold, fontSize = 15.sp)
                Spacer(Modifier.height(4.dp))
                Dim("Klíč je tvůj bezplatný vstupní průkaz ke službě. Podle něj služba pozná, že dotaz posíláš ty, a hlídá ti limity zdarma. Appka ho má zašifrovaný v telefonu a posílá ho jen té jedné službě.")
                Spacer(Modifier.height(6.dp))
                Dim("Stačí jeden klíč. Nejlepší start: Groq + Gemini – oba zdarma a bez karty. Každý další klíč = víc záloh a víc dotazů denně zdarma. Nic se neplatí; služby, které chtějí kartu, prostě přeskoč.")
            }
            ProviderId.entries.forEach { p ->
                val mine = keys.filter { it.provider == p.name }
                Spacer(Modifier.height(12.dp))
                Panel {
                    Row(Modifier.fillMaxWidth().clickable { open = if (open == p.name) null else p.name }, verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) {
                            Text(p.title.uppercase(), color = Hud.Cyan, fontWeight = FontWeight.Bold, letterSpacing = 2.sp)
                            HudLabel(if (mine.isEmpty()) "bez klíče" else "${mine.count { it.enabled }} aktivní", if (mine.any { it.enabled }) Hud.Green else Hud.Muted, 10)
                        }
                        Text(if (open == p.name) "−" else "+", color = Hud.Cyan, fontSize = 22.sp)
                    }
                    val info = KeyInfo.of(p)
                    Spacer(Modifier.height(6.dp))
                    HudChip(info.badge, if (info.recommended) Hud.Green else Hud.Muted, active = info.recommended)
                    Spacer(Modifier.height(6.dp))
                    Dim("Proč klíč: ${info.why}")
                    Dim("Co získáš: ${info.gain}")
                    Text("Cena: ${info.price}", color = if (info.price.startsWith("Zdarma")) Hud.Green else Hud.Yellow, fontSize = 13.sp, lineHeight = 18.sp)
                    mine.forEach { k ->
                        Spacer(Modifier.height(8.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Column(Modifier.weight(1f)) {
                                Text(k.label, color = if (k.enabled) Hud.Text else Hud.Muted, fontSize = 14.sp)
                                HudLabel(k.lastStatus ?: "neověřeno", if (k.lastStatus?.startsWith("OK") == true) Hud.Green else Hud.Yellow, 10)
                            }
                            MiniBtn("TEST", Hud.Cyan) { vm.testKey(k.id) }
                            MiniBtn(if (k.enabled) "ON" else "OFF", if (k.enabled) Hud.Green else Hud.Muted) { vm.toggleKey(k.id, !k.enabled) }
                            MiniBtn("✕", Hud.Red) { vm.deleteKey(k.id) }
                        }
                    }
                    if (open == p.name) {
                        var label by remember(p) { mutableStateOf("") }
                        var raw by remember(p) { mutableStateOf("") }
                        Spacer(Modifier.height(10.dp))
                        Dim(p.note)
                        Spacer(Modifier.height(8.dp))
                        HudLabel("◢ JAK ZÍSKAT KLÍČ", Hud.CyanDim, 11)
                        Spacer(Modifier.height(4.dp))
                        KeyInfo.of(p).steps.forEachIndexed { i, st ->
                            Row(Modifier.padding(vertical = 2.dp)) {
                                HudLabel("${i + 1}.", Hud.Cyan, 12, Modifier.width(22.dp))
                                Text(st, color = Hud.Text, fontSize = 13.sp, lineHeight = 18.sp)
                            }
                        }
                        Spacer(Modifier.height(10.dp))
                        if (p == ProviderId.CUSTOM) {
                            HudField(s.customBaseUrl, { u -> vm.updateSettings { it.copy(customBaseUrl = u.trim()) } }, "https://…/v1")
                            Spacer(Modifier.height(6.dp))
                        }
                        HudField(label, { label = it }, "Název (nepovinné)")
                        Spacer(Modifier.height(6.dp))
                        HudField(raw, { raw = it }, "Vlož API klíč", password = true)
                        Spacer(Modifier.height(8.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            if (p.keyUrl.isNotBlank()) HudButton("Získat klíč", { vm.openUrl(ctx, p.keyUrl) }, color = Hud.CyanDim)
                            HudButton("Vložit", { raw = clip.getText()?.text?.trim().orEmpty() }, color = Hud.CyanDim)
                            HudButton("Uložit", { vm.addKey(p, label, raw); raw = ""; label = "" }, filled = true)
                        }
                        if (p == ProviderId.OPENROUTER) {
                            Spacer(Modifier.height(8.dp))
                            HudButton("Přihlásit přes OpenRouter", { vm.openRouterLogin(ctx) }, color = Hud.Green, modifier = Modifier.fillMaxWidth())
                            Spacer(Modifier.height(4.dp))
                            Dim("Přihlásíš se v prohlížeči a klíč se uloží sám, nemusíš nic kopírovat.")
                        }
                    }
                }
            }
        }
    }
}

// =====================================================================================  MODELY

@Composable
fun ModelsScreen(vm: AppViewModel) {
    val models by vm.models.collectAsStateWithLifecycle()
    var q by remember { mutableStateOf("") }
    var showHidden by remember { mutableStateOf(false) }
    var customProvider by remember { mutableStateOf(ProviderId.OPENROUTER) }
    var customId by remember { mutableStateOf("") }
    val now = System.currentTimeMillis()
    val list = models.filter { (showHidden || !it.hidden) && (q.isBlank() || it.modelId.contains(q, true)) }

    Column(Modifier.fillMaxSize()) {
        SubHeader("Katalog modelů", { vm.go(Screen.SETTINGS) }) {
            val rcd by vm.refreshCooldownUntil.collectAsStateWithLifecycle()
            val rLeft = rememberSecondsLeft(rcd)
            Box(Modifier.padding(end = 8.dp)) {
                HudButton(if (rLeft > 0) "$rLeft s" else "Načíst", { vm.refreshModels() }, filled = rLeft == 0, enabled = rLeft == 0)
            }
        }
        LazyColumn(Modifier.fillMaxSize(), contentPadding = androidx.compose.foundation.layout.PaddingValues(horizontal = 16.dp, vertical = 4.dp)) {
            item {
                Dim("U OpenRouteru se berou jen modely s nulovou cenou. Skryté modely router nepoužije. Model, který opakovaně selže, se sám na čas vyřadí.")
                Spacer(Modifier.height(8.dp))
                HudField(q, { q = it }, "Hledat model…")
                HudSwitchRow("Zobrazit skryté", null, showHidden) { showHidden = it }
                SectionTitle("Přidat vlastní model ID")
                Segmented(listOf(ProviderId.OPENROUTER, ProviderId.GROQ, ProviderId.GEMINI, ProviderId.CUSTOM).map { it to it.short }, customProvider, { customProvider = it })
                Spacer(Modifier.height(6.dp))
                Row(verticalAlignment = Alignment.CenterVertically) {
                    HudField(customId, { customId = it }, "např. vendor/model:free", Modifier.weight(1f))
                    Spacer(Modifier.width(8.dp))
                    HudButton("Přidat", { vm.addCustomModel(customProvider, customId); customId = "" })
                }
                SectionTitle("${list.size} modelů")
            }
            items(list, key = { "${it.provider}|${it.modelId}" }) { m ->
                Row(Modifier.fillMaxWidth().padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text(m.modelId, color = if (m.hidden) Hud.Muted else Hud.Text, fontFamily = Hud.Mono, fontSize = 13.sp)
                        HudLabel(
                            "${ProviderId.of(m.provider)?.title ?: m.provider} · ${ctxLabel(m.contextLength)}" +
                                (if (m.supportsReasoning) " · reasoning" else "") + (if (m.custom) " · vlastní" else ""),
                            Hud.TextDim, 10,
                        )
                        if (m.brokenUntil > now) HudLabel("dočasně vyřazen po chybě", Hud.Red, 10)
                    }
                    if (m.brokenUntil > now) MiniBtn("↺", Hud.Yellow) { vm.unbreak(m) }
                    MiniBtn(if (m.hidden) "SKR" else "ZOBR", if (m.hidden) Hud.Muted else Hud.Green) { vm.setHidden(m, !m.hidden) }
                    if (m.custom) MiniBtn("✕", Hud.Red) { vm.removeModel(m) }
                }
            }
        }
    }
}

// =====================================================================================  VLÁKNA

@Composable
fun HistoryScreen(vm: AppViewModel) {
    val convs by vm.conversations.collectAsStateWithLifecycle()
    val current by vm.currentConv.collectAsStateWithLifecycle()
    val fmt = remember { SimpleDateFormat("d.M. HH:mm", Locale.getDefault()) }
    Column(Modifier.fillMaxSize()) {
        SubHeader("Vlákna", { vm.go(Screen.CHAT) }) {
            Box(Modifier.padding(end = 8.dp)) { HudButton("+ Nové", { vm.newChat() }, filled = true) }
        }
        if (convs.isEmpty()) Dim("Zatím žádná vlákna.", Modifier.padding(16.dp))
        LazyColumn(Modifier.fillMaxSize(), contentPadding = androidx.compose.foundation.layout.PaddingValues(horizontal = 16.dp, vertical = 4.dp)) {
            items(convs, key = { it.id }) { c ->
                Row(
                    Modifier.fillMaxWidth().padding(vertical = 5.dp)
                        .hudFrame(if (c.id == current) Hud.Cyan else Hud.CyanFaint, if (c.id == current) Hud.Cyan else null)
                        .clickable { vm.selectConv(c.id); vm.go(Screen.CHAT) }.padding(start = 14.dp, top = 10.dp, bottom = 10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(Modifier.weight(1f)) {
                        Text(c.title, color = Hud.Text, fontSize = 15.sp, maxLines = 2)
                        HudLabel(fmt.format(Date(c.updatedAt)), Hud.Muted, 10)
                    }
                    MiniBtn("✕", Hud.Red) { vm.deleteConv(c.id) }
                }
            }
        }
    }
}

// =====================================================================================  HLÁŠENÍ CHYBY

@Composable
fun ReportScreen(vm: AppViewModel) {
    var note by rememberSaveable { mutableStateOf("") }
    val clip = LocalClipboardManager.current
    val text = remember(note) { vm.reportText(note) }
    Column(Modifier.fillMaxSize()) {
        SubHeader("Nahlásit chybu", { vm.go(Screen.SETTINGS) })
        ScrollPage {
            Dim("Pošle vývojáři verzi appky, typ telefonu, nastavení a posledních pár kroků včetně chyb. API klíče, jméno ani obsah tvých konverzací se neposílají. Nic nemusíš vyplňovat.")
            Spacer(Modifier.height(10.dp))
            HudField(note, { note = it }, "Co se stalo? (nepovinné)", singleLine = false, minLines = 3)
            Spacer(Modifier.height(10.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                HudButton("Odeslat vývojáři", { vm.sendReport(text) }, filled = true, modifier = Modifier.weight(1f))
                HudButton("Kopírovat", { clip.setText(AnnotatedString(text)); vm.toast("Hlášení zkopírováno") }, modifier = Modifier.weight(1f))
            }
            SectionTitle("Co přesně se odešle")
            Box(Modifier.fillMaxWidth().background(Hud.Code).border(1.dp, Hud.CyanFaint, RectangleShape).padding(10.dp)) {
                SelectionContainer { Text(text, color = Hud.TextDim, fontFamily = Hud.Mono, fontSize = 11.sp, lineHeight = 15.sp) }
            }
        }
    }
}

// =====================================================================================  CO JE NOVÉHO

@Composable
fun ChangelogScreen(vm: AppViewModel) {
    val releases by vm.releases.collectAsStateWithLifecycle()
    val update by vm.update.collectAsStateWithLifecycle()
    val ctx = LocalContext.current
    LaunchedEffect(Unit) { if (releases == null) vm.loadReleases() }
    Column(Modifier.fillMaxSize()) {
        SubHeader("Co je nového", { vm.go(Screen.SETTINGS) })
        ScrollPage {
            HudLabel("NAINSTALOVÁNO: ${BuildConfig.VERSION_NAME}", Hud.Green, 12)
            update?.let { up ->
                Spacer(Modifier.height(8.dp))
                HudButton("Stáhnout ${up.tag}", { vm.downloadUpdate(ctx) }, color = Hud.Green, filled = true, modifier = Modifier.fillMaxWidth())
            }
            when {
                releases == null -> Dim("Načítám…", Modifier.padding(top = 12.dp))
                releases!!.isEmpty() -> Dim("Zatím žádné zveřejněné verze.", Modifier.padding(top = 12.dp))
                else -> releases!!.forEach { r ->
                    Spacer(Modifier.height(12.dp))
                    Panel {
                        val mine = r.tag_name.endsWith(".${BuildConfig.VERSION_CODE}")
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(r.tag_name, color = Hud.Cyan, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                            if (mine) HudChip("TVOJE VERZE", Hud.Green, active = true)
                        }
                        r.published_at?.take(10)?.let { HudLabel(it, Hud.Muted, 10) }
                        Spacer(Modifier.height(6.dp))
                        MarkdownText(r.body.orEmpty().ifBlank { "Bez poznámek." })
                    }
                }
            }
        }
    }
}


/** Počet zbývajících sekund do času [until], obnovuje se každou sekundu. */
@Composable
fun rememberSecondsLeft(until: Long): Int {
    var now by remember { mutableStateOf(System.currentTimeMillis()) }
    LaunchedEffect(until) {
        while (true) {
            now = System.currentTimeMillis()
            if (now >= until) break
            kotlinx.coroutines.delay(500)
        }
    }
    return ((until - now + 999) / 1000).toInt().coerceAtLeast(0)
}
