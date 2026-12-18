package cz.darkwest.airouter.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import cz.darkwest.airouter.core.ProviderId
import cz.darkwest.airouter.voice.Tts
import kotlin.math.roundToInt

/** Nastavení čtení nahlas: výběr hlasového enginu, hlasu, klíčů a rychlosti. */
@Composable
fun VoiceSettings(vm: AppViewModel) {
    val st by vm.settings.collectAsStateWithLifecycle()
    val keys by vm.keys.collectAsStateWithLifecycle()
    val speaking by vm.speaking.collectAsStateWithLifecycle()
    val ctx = LocalContext.current
    val hasGemini = keys.any { it.provider == ProviderId.GEMINI.name && it.enabled }
    val hasAzure = keys.any { it.provider == Tts.KEY_AZURE }
    val hasEleven = keys.any { it.provider == Tts.KEY_ELEVEN }
    fun ready(e: String) = when (e) {
        Tts.GEMINI -> hasGemini; Tts.AZURE -> hasAzure; Tts.ELEVEN -> hasEleven; else -> true
    }

    Dim("Přehrávač otevřeš tlačítkem 🔊 NAHLAS pod odpovědí. Pro zvuk jako z audioknihy vyber AI hlas – hlas telefonu zní vždycky trochu roboticky.")
    Spacer(Modifier.height(10.dp))
    HudLabel("◢ HLAS", Hud.CyanDim, 11)
    Spacer(Modifier.height(6.dp))
    Row(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState())) {
        listOf(Tts.AUTO, Tts.GEMINI, Tts.AZURE, Tts.ELEVEN, Tts.PHONE).forEach { e ->
            val on = st.ttsEngine == e
            val ok = ready(e)
            Box(
                Modifier.padding(end = 6.dp)
                    .then(if (on) Modifier.glow(Hud.Green, 8.dp).background(Hud.Green.copy(alpha = 0.16f)) else Modifier)
                    .border(1.dp, if (on) Hud.Green else Hud.CyanFaint, RectangleShape)
                    .clickable { vm.updateSettings { it.copy(ttsEngine = e) } }
                    .padding(horizontal = 12.dp, vertical = 10.dp),
            ) {
                Text(
                    Tts.label(e).uppercase() + if (e != Tts.AUTO && e != Tts.PHONE) (if (ok) " ✓" else " ·") else "",
                    color = if (on) Hud.Green else if (ok) Hud.Text else Hud.Muted,
                    fontFamily = Hud.Mono, fontSize = 12.sp, fontWeight = FontWeight.Bold,
                )
            }
        }
    }
    Spacer(Modifier.height(8.dp))

    when (st.ttsEngine) {
        Tts.AUTO -> {
            Dim("Použije nejlepší dostupný hlas: Azure → Gemini → ElevenLabs → telefon. Když jednomu dojde limit, přepne se sám uprostřed čtení a pokračuje stejnou větou.")
            Spacer(Modifier.height(6.dp))
            listOf(Tts.AZURE, Tts.GEMINI, Tts.ELEVEN).forEach { e ->
                Text("${if (ready(e)) "✓" else "✗"} ${Tts.label(e)}${if (ready(e)) "" else " – bez klíče (klepni nahoře a nastav)"}",
                    color = if (ready(e)) Hud.Green else Hud.Muted, fontSize = 13.sp)
            }
        }
        Tts.GEMINI -> {
            Text("Nejpřirozenější projev zdarma – čte jako vypravěč audioknihy, s pauzami a intonací.", color = Hud.Text, fontSize = 13.sp)
            Dim(if (hasGemini) "Používá tvůj Gemini klíč. Zdarma jen zhruba 10 přečtení denně (podle zkušeností uživatelů, neověřeno) – appka proto posílá dlouhé bloky a přečtené ukládá, opakování nic nestojí. Po vyčerpání se sama přepne." else "Nejdřív přidej Gemini klíč v Nastavení → API klíče.")
            Spacer(Modifier.height(6.dp))
            Tts.geminiVoices.forEach { (name, desc) -> VoiceRow("$name · $desc", st.geminiVoice == name) { vm.updateSettings { it.copy(geminiVoice = name) } } }
        }
        Tts.AZURE -> {
            Text("Profesionální neurální hlasy Microsoftu (Antonín, Vlasta). Zdarma 500 000 znaků měsíčně – stovky přečtených odpovědí.", color = Hud.Text, fontSize = 13.sp)
            Spacer(Modifier.height(6.dp))
            Tts.azureVoices.forEach { (id, label) -> VoiceRow(label, st.azureVoice == id) { vm.updateSettings { it.copy(azureVoice = id) } } }
            Spacer(Modifier.height(8.dp))
            KeyBox(
                vm, Tts.KEY_AZURE, hasAzure, "https://portal.azure.com",
                listOf(
                    "Na portal.azure.com si založ účet. Microsoft chce kartu jen na ověření – nic se nestrhne (klidně virtuální karta).",
                    "Vytvoř prostředek „Speech“ (Azure AI Speech), cenová úroveň Free F0, oblast West Europe.",
                    "Po vytvoření otevři Keys and Endpoint, zkopíruj KEY 1 a vlož ho sem.",
                    "Oblast nech „westeurope“ (nebo napiš tu, kterou jsi vybral).",
                ),
                note = "Postup je podle mých znalostí, krok za krokem jsem ho neověřil.",
            )
            Spacer(Modifier.height(6.dp))
            HudLabel("OBLAST (REGION)", Hud.Muted, 10)
            HudField(st.azureRegion, { r -> vm.updateSettings { it.copy(azureRegion = r.trim()) } }, "westeurope")
        }
        Tts.ELEVEN -> {
            Text("Špičkové hlasy, které nejvíc připomínají skutečného vypravěče. Zdarma ale jen asi 10 minut čtení měsíčně.", color = Hud.Text, fontSize = 13.sp)
            Spacer(Modifier.height(8.dp))
            KeyBox(
                vm, Tts.KEY_ELEVEN, hasEleven, "https://elevenlabs.io/app/settings/api-keys",
                listOf(
                    "Zaregistruj se na elevenlabs.io (zdarma, bez karty).",
                    "Otevři nastavení → API Keys a dej Create API key.",
                    "U oprávnění povol Text to Speech a čtení hlasů (Voices).",
                    "Klíč zkopíruj a vlož sem. Hlas appka vybere sama (hluboký mužský vypravěč).",
                ),
            )
        }
        Tts.PHONE -> {
            HudSlider("Výška hlasu", "%.1f".format(st.ttsPitch), st.ttsPitch, 0.6f..1.6f) { v ->
                vm.updateSettings { it.copy(ttsPitch = (v * 10).roundToInt() / 10f) }
            }
            LaunchedEffect(Unit) { vm.refreshVoices() }
            VoicePanel(vm)
        }
    }

    if (st.ttsEngine != Tts.PHONE) {
        Spacer(Modifier.height(10.dp))
        HudSwitchRow(
            "Okamžitý start", "Gemini a ElevenLabs se chystají pár vteřin. Zapnuté = první větu hned přečte telefon a AI hlas plynule naváže. Azure startuje skoro hned i bez toho.",
            st.instantVoice,
        ) { v -> vm.updateSettings { it.copy(instantVoice = v) } }
    }
    Spacer(Modifier.height(10.dp))
    HudSlider("Rychlost čtení", "%.1f×".format(st.ttsRate), st.ttsRate, 0.5f..2.0f) { v ->
        vm.updateSettings { it.copy(ttsRate = (v * 10).roundToInt() / 10f) }
    }
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        HudButton("▶ Vyzkoušet hlas", { vm.testVoice() }, color = Hud.Green, filled = true, modifier = Modifier.weight(1f))
        if (speaking) HudButton("■ Stop", { vm.stopSpeaking() }, color = Hud.Yellow)
    }
}

@Composable
private fun VoiceRow(label: String, on: Boolean, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().padding(vertical = 2.dp)
            .border(1.dp, if (on) Hud.Green else Hud.CyanFaint, RectangleShape)
            .background(if (on) Hud.Green.copy(alpha = 0.10f) else Color.Transparent)
            .clickable(onClick = onClick).padding(horizontal = 10.dp, vertical = 9.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(label, color = if (on) Hud.Green else Hud.Text, fontSize = 13.sp, modifier = Modifier.weight(1f))
        if (on) Text("✓", color = Hud.Green, fontSize = 14.sp)
    }
}

@Composable
internal fun KeyBox(vm: AppViewModel, name: String, has: Boolean, url: String, steps: List<String>, note: String? = null) {
    val ctx = LocalContext.current
    var raw by remember { mutableStateOf("") }
    HudLabel("◢ JAK ZÍSKAT KLÍČ", Hud.CyanDim, 11)
    Spacer(Modifier.height(4.dp))
    steps.forEachIndexed { i, s ->
        Row(Modifier.padding(vertical = 2.dp)) {
            HudLabel("${i + 1}.", Hud.Cyan, 12, Modifier.width(22.dp))
            Text(s, color = Hud.Text, fontSize = 13.sp, lineHeight = 18.sp)
        }
    }
    if (note != null) Dim(note)
    Spacer(Modifier.height(8.dp))
    if (has) Text("✓ Klíč je uložený (šifrovaně)", color = Hud.Green, fontSize = 13.sp)
    HudField(raw, { raw = it }, if (has) "Vložit nový klíč…" else "Vlož klíč", password = true)
    Spacer(Modifier.height(6.dp))
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        HudButton("Získat klíč", { vm.openUrl(ctx, url) }, color = Hud.CyanDim)
        HudButton("Uložit", { vm.saveTtsKey(name, raw); raw = "" }, filled = true, enabled = raw.isNotBlank())
        if (has) HudButton("Smazat", { vm.saveTtsKey(name, "") }, color = Hud.Red)
    }
}
