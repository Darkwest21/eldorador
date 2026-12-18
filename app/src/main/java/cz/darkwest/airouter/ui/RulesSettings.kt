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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import cz.darkwest.airouter.core.ProviderId
import cz.darkwest.airouter.data.Rules

private fun providerTitle(p: String) = runCatching { ProviderId.valueOf(p).title }.getOrDefault(p)

/** Moje pravidla pro všechny modely + doplňková pravidla pro vybrané modely. */
@Composable
fun RulesSettings(vm: AppViewModel) {
    val st by vm.settings.collectAsStateWithLifecycle()
    val models by vm.models.collectAsStateWithLifecycle()
    var picking by remember { mutableStateOf(false) }
    var query by remember { mutableStateOf("") }

    Dim("Posílá se s každým dotazem všem modelům. Piš normálně česky, jednu věc na řádek.")
    Spacer(Modifier.height(6.dp))
    HudField(st.globalRules, { t -> vm.updateSettings { it.copy(globalRules = t) } }, "Např. odpovídej stručně…",
        singleLine = false, minLines = 4, maxLines = 10)
    Spacer(Modifier.height(6.dp))
    HudLabel("RYCHLE PŘIDAT", Hud.Muted, 10)
    Spacer(Modifier.height(4.dp))
    Row(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState())) {
        Rules.quick.forEach { (label, line) ->
            val has = st.globalRules.contains(line)
            Box(
                Modifier.padding(end = 6.dp)
                    .border(1.dp, if (has) Hud.Green else Hud.CyanFaint, RectangleShape)
                    .clickable {
                        vm.updateSettings {
                            it.copy(globalRules = if (has) it.globalRules.replace(line, "").replace("\n\n\n", "\n\n").trim()
                            else (it.globalRules.trimEnd() + "\n" + line).trim())
                        }
                    }
                    .padding(horizontal = 10.dp, vertical = 8.dp),
            ) { Text((if (has) "✓ " else "+ ") + label, color = if (has) Hud.Green else Hud.Text, fontSize = 12.sp) }
        }
    }
    Spacer(Modifier.height(6.dp))
    HudButton("Obnovit výchozí", { vm.updateSettings { it.copy(globalRules = Rules.DEFAULT) } }, color = Hud.CyanDim)

    Spacer(Modifier.height(14.dp))
    HudLabel("◢ PRAVIDLA PRO KONKRÉTNÍ MODEL", Hud.CyanDim, 11)
    Spacer(Modifier.height(4.dp))
    Dim("Přidají se navíc jen u vybraného modelu. Např. u kódovacího „piš jen kód, bez vysvětlování“.")
    Spacer(Modifier.height(6.dp))

    st.modelRules.toSortedMap().forEach { (key, text) ->
        val (prov, model) = key.substringBefore('/') to key.substringAfter('/')
        Column(Modifier.fillMaxWidth().padding(vertical = 4.dp).border(1.dp, Hud.CyanFaint, RectangleShape).padding(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(model, color = Hud.Cyan, fontSize = 13.sp, fontWeight = FontWeight.Bold)
                    Text(providerTitle(prov), color = Hud.Muted, fontSize = 11.sp)
                }
                Text("✕", color = Hud.Red, fontSize = 18.sp, modifier = Modifier
                    .clickable { vm.updateSettings { it.copy(modelRules = it.modelRules - key) } }.padding(8.dp))
            }
            HudField(text, { t -> vm.updateSettings { it.copy(modelRules = it.modelRules + (key to t)) } },
                "Pravidla jen pro tento model…", singleLine = false, minLines = 2)
        }
    }

    if (!picking) {
        HudButton("+ Přidat model", { picking = true; query = "" }, filled = true)
    } else {
        HudField(query, { query = it }, "Hledej model…")
        Spacer(Modifier.height(4.dp))
        val list = models.filter { !it.hidden && Rules.key(it.provider, it.modelId) !in st.modelRules }
            .filter { query.isBlank() || it.modelId.contains(query, true) || providerTitle(it.provider).contains(query, true) }
            .sortedWith(compareBy({ it.provider }, { it.modelId })).take(40)
        if (list.isEmpty()) Dim("Nic nenalezeno. Modely se načtou, až přidáš API klíč.")
        list.forEach { m ->
            Row(
                Modifier.fillMaxWidth().padding(vertical = 1.dp).background(Hud.CyanFaint.copy(alpha = 0.08f))
                    .clickable {
                        vm.updateSettings { it.copy(modelRules = it.modelRules + (Rules.key(m.provider, m.modelId) to "")) }
                        picking = false
                    }.padding(horizontal = 10.dp, vertical = 9.dp),
            ) {
                Text(m.modelId, color = Hud.Text, fontSize = 13.sp, modifier = Modifier.weight(1f))
                Text(providerTitle(m.provider), color = Hud.Muted, fontSize = 11.sp)
            }
        }
        Spacer(Modifier.height(6.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) { HudButton("Zrušit", { picking = false }, color = Hud.CyanDim) }
    }
}
