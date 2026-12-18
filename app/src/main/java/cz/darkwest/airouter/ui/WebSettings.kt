package cz.darkwest.airouter.ui

import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import cz.darkwest.airouter.net.WebSearch

@Composable
fun WebSettings(vm: AppViewModel) {
    val st by vm.settings.collectAsStateWithLifecycle()
    val keys by vm.keys.collectAsStateWithLifecycle()
    val has = keys.any { it.provider == WebSearch.KEY_TAVILY }

    Dim("Před odpovědí AI prohledá internet a odpoví podle aktuálních stránek s čísly zdrojů [1]. Pod odpovědí najdeš klikací odkazy. Přepínač 🌐 je i nahoře v chatu.")
    Spacer(Modifier.height(8.dp))
    Segmented(
        listOf(WebSearch.AUTO to "Auto", WebSearch.ON to "Vždy", WebSearch.OFF to "Vypnuto"), st.webMode,
        { m -> vm.updateSettings { it.copy(webMode = m) } },
    )
    Spacer(Modifier.height(6.dp))
    Dim(when (st.webMode) {
        WebSearch.ON -> "Hledá u každého dotazu. Nejpřesnější, ale odpověď přijde asi o 1–2 s později."
        WebSearch.OFF -> "Nehledá nikdy – AI odpovídá jen z toho, co ví (může být zastaralé)."
        else -> "Hledá, když dotaz zní na aktuální nebo ověřitelná fakta (ceny, dnes, novinky, kdo je, ověř, 2026…). Kód a povídání bez hledání."
    })
    Spacer(Modifier.height(12.dp))
    Text(
        if (has) "✓ Hledáš přes vlastní Tavily klíč – 1 000 hledání měsíčně zdarma." else "Funguje hned i bez klíče (s omezeným limitem, kolik přesně Tavily neuvádí). Když narazíš na limit, přidej si klíč zdarma:",
        color = if (has) Hud.Green else Hud.Text, fontSize = 13.sp,
    )
    Spacer(Modifier.height(8.dp))
    KeyBox(
        vm, WebSearch.KEY_TAVILY, has, "https://app.tavily.com",
        listOf(
            "Otevři app.tavily.com a přihlas se (třeba přes Google). Karta není potřeba.",
            "Na úvodní stránce (Overview) je hned tvůj API klíč začínající tvly-.",
            "Zkopíruj ho a vlož sem. Máš 1 000 hledání měsíčně, limit se obnoví vždy 1. v měsíci.",
        ),
    )
}
