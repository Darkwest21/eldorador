package cz.darkwest.airouter.ui

import android.content.ActivityNotFoundException
import android.content.Intent
import android.speech.RecognizerIntent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import cz.darkwest.airouter.core.Category
import cz.darkwest.airouter.core.Mode
import cz.darkwest.airouter.core.ProviderId
import cz.darkwest.airouter.data.MessageEntity
import cz.darkwest.airouter.data.MsgStatus
import cz.darkwest.airouter.router.Heuristic
import cz.darkwest.airouter.router.Level
import kotlinx.coroutines.launch

@Composable
fun ChatScreen(vm: AppViewModel) {
    val settings by vm.settings.collectAsStateWithLifecycle()
    val messages by vm.messages.collectAsStateWithLifecycle()
    val usage by vm.usage.collectAsStateWithLifecycle()
    val keys by vm.keys.collectAsStateWithLifecycle()
    val chains by vm.chains.collectAsStateWithLifecycle()
    val running by vm.running.collectAsStateWithLifecycle()
    val active by vm.active.collectAsStateWithLifecycle()
    val cooldowns by vm.cooldowns.collectAsStateWithLifecycle()
    val conv by vm.currentConv.collectAsStateWithLifecycle()
    val update by vm.update.collectAsStateWithLifecycle()
    val updStatus by vm.updStatus.collectAsStateWithLifecycle()
    val ctx = LocalContext.current

    var input by rememberSaveable { mutableStateOf("") }
    val mode = Mode.entries.firstOrNull { it.name == settings.mode } ?: Mode.AUTO
    val isRunning = conv in running
    val providersWithKeys = keys.filter { it.enabled }.mapNotNull { ProviderId.of(it.provider) }.distinct()
    val predicted: Category = remember(input, messages.size) {
        val src = input.ifBlank { messages.lastOrNull { it.role == "user" }?.content.orEmpty() }
        Heuristic.classify(src)
    }

    Column(Modifier.fillMaxSize()) {
        // ---------------------------------------------------- hlavička
        Row(Modifier.fillMaxWidth().padding(start = 16.dp, end = 6.dp, top = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            Text(
                "ELDORADOR", color = Hud.Cyan, fontSize = 20.sp, fontWeight = FontWeight.Bold, letterSpacing = 3.sp,
                modifier = Modifier.weight(1f),
            )
            HudChip(
                "${mode.label} ▸ ${if (mode == Mode.MANUAL) settings.manualModel.substringAfterLast('/').take(14).ifBlank { "?" } else predicted.short}",
                Hud.Cyan, active = true,
            ) {
                val next = Mode.entries[(mode.ordinal + 1) % Mode.entries.size]
                vm.setMode(next)
                vm.toast("Režim ${next.label}")
            }
            val wm = settings.webMode
            val wc = when (wm) { cz.darkwest.airouter.net.WebSearch.ON -> Hud.Green; cz.darkwest.airouter.net.WebSearch.OFF -> Hud.Muted; else -> Hud.Cyan }
            Box(
                Modifier.padding(start = 4.dp).border(1.dp, wc, RectangleShape)
                    .clickable {
                        val next = when (wm) {
                            cz.darkwest.airouter.net.WebSearch.AUTO -> cz.darkwest.airouter.net.WebSearch.ON
                            cz.darkwest.airouter.net.WebSearch.ON -> cz.darkwest.airouter.net.WebSearch.OFF
                            else -> cz.darkwest.airouter.net.WebSearch.AUTO
                        }
                        vm.updateSettings { it.copy(webMode = next) }
                        vm.toast(when (next) {
                            cz.darkwest.airouter.net.WebSearch.ON -> "Web: hledám u každého dotazu"
                            cz.darkwest.airouter.net.WebSearch.OFF -> "Web: vypnuto"
                            else -> "Web: hledám, když dotaz zní na aktuální fakta"
                        })
                    }.padding(horizontal = 8.dp, vertical = 7.dp),
            ) { Text("🌐 " + cz.darkwest.airouter.net.WebSearch.label(wm), color = wc, fontSize = 11.sp, fontWeight = FontWeight.Bold) }
            Box(
                Modifier.padding(horizontal = 4.dp).border(1.dp, Hud.CyanDim, RectangleShape)
                    .clickable { vm.go(Screen.HISTORY) }.padding(horizontal = 10.dp, vertical = 7.dp),
            ) { Text("CHAT", color = Hud.Cyan, fontSize = 12.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.sp) }
            IconText("⚙") { vm.go(Screen.SETTINGS) }
        }

        // ---------------------------------------------------- hands-free stav (vždy jasně vidět)
        Row(
            Modifier.fillMaxWidth().padding(start = 16.dp, end = 16.dp, top = 8.dp)
                .then(if (settings.handsFree) Modifier.glow(Hud.Green, 10.dp).background(Hud.Green.copy(alpha = 0.18f)) else Modifier)
                .border(1.dp, if (settings.handsFree) Hud.Green else Hud.CyanFaint, RectangleShape)
                .clickable { vm.setHandsFree(!settings.handsFree) }
                .padding(horizontal = 12.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                if (settings.handsFree) "🎧 HANDS-FREE ZAPNUTO · odpovědi čte nahlas" else "🔇 Hands-free vypnuto · appka nemluví",
                color = if (settings.handsFree) Hud.Green else Hud.Muted, fontSize = 13.sp, fontWeight = FontWeight.Bold,
                modifier = Modifier.weight(1f),
            )
            Text(
                if (settings.handsFree) "VYPNOUT" else "ZAPNOUT",
                color = if (settings.handsFree) Hud.Yellow else Hud.CyanDim, fontFamily = Hud.Mono, fontSize = 12.sp,
                modifier = Modifier.border(1.dp, if (settings.handsFree) Hud.Yellow else Hud.CyanFaint, RectangleShape).padding(horizontal = 10.dp, vertical = 6.dp),
            )
        }

        // ---------------------------------------------------- kvóty
        if (providersWithKeys.isNotEmpty()) {
            Row(
                Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()).padding(horizontal = 16.dp, vertical = 10.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                usage.filter { it.provider in providersWithKeys }.forEach { u ->
                    val col = Hud.level(u.level)
                    Column(
                        Modifier.width(108.dp).border(1.dp, if (u.level == Level.FULL) Hud.Red.copy(alpha = 0.6f) else Hud.CyanFaint, RectangleShape)
                            .clickable { vm.go(Screen.LIMITS) }.padding(horizontal = 8.dp, vertical = 6.dp),
                        verticalArrangement = Arrangement.spacedBy(5.dp),
                    ) {
                        HudLabel(u.provider.title.uppercase(), Hud.TextDim, 10)
                        Bar(if (u.rpd > 0) u.rpdUsed / u.rpd.toFloat() else u.rpmUsed / u.rpm.coerceAtLeast(1).toFloat(), col)
                        HudLabel(
                            when {
                                u.cooldownUntil > System.currentTimeMillis() -> "PAUZA"
                                u.level == Level.FULL -> "LIMIT"
                                u.rpd > 0 -> "${u.rpdUsed}/${u.rpd}"
                                else -> "${u.rpmUsed}/${u.rpm} /min"
                            }, col, 10,
                        )
                    }
                }
            }
        }

        // ---------------------------------------------------- aktualizace
        update?.let { up ->
            if (up.number != settings.skipUpdate) {
                Column(Modifier.padding(horizontal = 16.dp, vertical = 4.dp).fillMaxWidth().hudFrame(Hud.Green, Hud.Green).padding(12.dp)) {
                    Text("Nová verze ${up.tag}", color = Hud.Green, fontWeight = FontWeight.Bold, fontSize = 15.sp)
                    Dim(updStatus ?: "Stáhne se z GitHubu${if (up.size > 0) " (%.1f MB)".format(up.size / 1048576.0) else ""} do Stažených. Pak dej Aktualizovat – vlákna i klíče zůstanou a soubor se po instalaci sám smaže.")
                    Spacer(Modifier.height(8.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        HudButton("Stáhnout", { vm.downloadUpdate(ctx) }, color = Hud.Green, filled = true)
                        HudButton("Co je nového", { vm.go(Screen.CHANGELOG) }, color = Hud.CyanDim)
                        HudButton("Později", { vm.skipUpdate(up.number) }, color = Hud.Muted)
                    }
                }
            }
        }

        // ---------------------------------------------------- zprávy
        val listState = rememberLazyListState()
        val lastLen = messages.lastOrNull()?.content?.length ?: 0
        LaunchedEffect(messages.size, lastLen) {
            if (messages.isNotEmpty()) listState.scrollToItem(listState.layoutInfo.totalItemsCount.coerceAtLeast(1) - 1, Int.MAX_VALUE / 2)
        }
        val chatItems = remember(messages) { groupMessages(messages) }
        Box(Modifier.weight(1f).fillMaxWidth()) {
            if (messages.isEmpty()) {
                EmptyState(vm, providersWithKeys.isEmpty())
            } else {
                LazyColumn(
                    state = listState, modifier = Modifier.fillMaxSize(),
                    contentPadding = androidx.compose.foundation.layout.PaddingValues(horizontal = 16.dp, vertical = 12.dp),
                    verticalArrangement = Arrangement.spacedBy(14.dp),
                ) {
                    items(chatItems, key = { it.key }) { item ->
                        when (item) {
                            is ChatItem.User -> UserBubble(item.m)
                            is ChatItem.Answer -> AnswerPanel(vm, item.m, isRunning)
                            is ChatItem.Compare -> ComparePanel(vm, item.list)
                        }
                    }
                }
            }
        }

        // ---------------------------------------------------- řetězec
        val catForChain = if (mode == Mode.MANUAL) null else predicted
        val chain = if (catForChain != null) chains.filter { it.category == catForChain.name } else emptyList()
        Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 4.dp)) {
            HudLabel(
                when (mode) {
                    Mode.MANUAL -> "◢ MANUÁL · ${settings.manualProvider.ifBlank { "vyber model v Routeru" }}"
                    Mode.COMPARE -> "◢ COMPARE · DVA MODELY NARAZ"
                    Mode.AUTO -> "◢ ŘETĚZEC ${predicted.label.uppercase()}"
                }, Hud.CyanDim, 11,
            )
            Spacer(Modifier.height(6.dp))
            if (mode == Mode.AUTO) {
                if (chain.isEmpty()) Dim("Řetězec je prázdný – přidej klíč nebo ho sestav v Routeru.")
                Row(
                    Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    chain.forEachIndexed { i, e ->
                        val p = ProviderId.of(e.provider)
                        val tag = "${e.provider}|${e.modelId}"
                        val cdUntil = maxOf(cooldowns[tag] ?: 0L, cooldowns[e.provider] ?: 0L)
                        val u = usage.firstOrNull { it.provider == p }
                        val dead = cdUntil > System.currentTimeMillis() || u?.level == Level.FULL
                        val isActive = isRunning && active[conv] == tag
                        val color = when {
                            dead -> Hud.Red
                            u?.level == Level.NEAR -> Hud.Yellow
                            isActive -> Hud.Cyan
                            else -> Hud.CyanDim
                        }
                        if (i > 0) Box(Modifier.width(10.dp).height(1.dp).background(if (dead) Hud.Red else Hud.CyanFaint))
                        HudChip(
                            "${p?.short ?: e.provider} ${e.modelId.substringAfterLast('/').take(16)}",
                            color, active = isActive, struck = dead,
                        )
                    }
                }
            }
        }

        // ---------------------------------------------------- hlas
        val speaking by vm.speaking.collectAsStateWithLifecycle()
        val listenLauncher = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { res ->
            val t = res.data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()?.trim()
            when {
                t.isNullOrBlank() -> if (settings.handsFree) vm.toast("Nic jsem neslyšel – klepni na 🎤")
                settings.handsFree -> vm.send(t.orEmpty())
                else -> input = (input.trimEnd() + " " + t.orEmpty()).trim()
            }
        }
        fun listen() {
            vm.stopSpeaking()
            val i = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE, "cs-CZ")
                .putExtra(RecognizerIntent.EXTRA_PROMPT, if (settings.handsFree) "Hands-free: mluv…" else "Mluv…")
            try { listenLauncher.launch(i) } catch (e: ActivityNotFoundException) { vm.toast("Rozpoznávání řeči v telefonu chybí (aplikace Google)") }
        }
        LaunchedEffect(Unit) { vm.listenRequests.collect { listen() } }
        if (speaking) {
            Row(
                Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 4.dp).hudFrame(Hud.Green, null).padding(horizontal = 12.dp, vertical = 6.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                HudLabel("🔊 ČTU NAHLAS${if (settings.handsFree) " · HANDS-FREE" else ""}", Hud.Green, 11, Modifier.weight(1f))
                SmallAction("■ Stop", Hud.Yellow) { vm.stopSpeaking() }
            }
        }

        // ---------------------------------------------------- vstup
        val pending by vm.pendingImages.collectAsStateWithLifecycle()
        PendingPhotos(vm, canSend = !isRunning)
        Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 10.dp), verticalAlignment = Alignment.Bottom) {
            AttachButton(vm, 44.dp)
            Spacer(Modifier.width(6.dp))
            Box(
                Modifier.size(44.dp).border(1.dp, if (settings.handsFree) Hud.Green else Hud.CyanFaint, RectangleShape)
                    .clickable { listen() },
                contentAlignment = Alignment.Center,
            ) { Text("🎤", fontSize = 20.sp) }
            Spacer(Modifier.width(6.dp))
            HudField(
                input, { input = it }, if (providersWithKeys.isEmpty()) "> nejdřív přidej API klíč" else if (pending.isNotEmpty()) "> co s fotkou?" else "> zadej dotaz…",
                Modifier.weight(1f), singleLine = false, maxLines = 6,
            )
            Spacer(Modifier.width(8.dp))
            Box(
                Modifier.size(48.dp).glow(if (isRunning) Hud.Red else Hud.Cyan, 14.dp)
                    .background((if (isRunning) Hud.Red else Hud.Cyan).copy(alpha = 0.2f))
                    .border(1.dp, if (isRunning) Hud.Red else Hud.Cyan, RectangleShape)
                    .clickable {
                        if (isRunning) vm.stop()
                        else if (input.isNotBlank() || pending.isNotEmpty()) { vm.send(input); input = "" }
                    },
                contentAlignment = Alignment.Center,
            ) {
                Text(if (isRunning) "■" else "➤", color = if (isRunning) Hud.Red else Hud.Cyan, fontSize = 20.sp)
            }
        }
    }
}

@Composable
private fun IconText(t: String, color: Color = Hud.Cyan, onClick: () -> Unit) {
    Box(Modifier.size(44.dp).clickable(onClick = onClick), contentAlignment = Alignment.Center) {
        Text(t, color = color, fontSize = 22.sp)
    }
}

sealed class ChatItem(val key: String) {
    class User(val m: MessageEntity) : ChatItem("u${m.id}")
    class Answer(val m: MessageEntity) : ChatItem("a${m.id}")
    class Compare(val list: List<MessageEntity>) : ChatItem("c${list.first().id}")
}

fun groupMessages(ms: List<MessageEntity>): List<ChatItem> {
    val out = mutableListOf<ChatItem>()
    var i = 0
    while (i < ms.size) {
        val m = ms[i]
        if (m.role == "user") { out += ChatItem.User(m); i++; continue }
        if (m.compareGroup != null) {
            val g = ms.drop(i).takeWhile { it.role == "assistant" && it.compareGroup == m.compareGroup }
            out += ChatItem.Compare(g)
            i += g.size
            continue
        }
        out += ChatItem.Answer(m)
        i++
    }
    return out
}

@Composable
private fun EmptyState(vm: AppViewModel, noKeys: Boolean) {
    Column(Modifier.fillMaxSize().padding(20.dp), verticalArrangement = Arrangement.Center) {
        Panel {
            if (noKeys) {
                Text("Vítej v Eldoradoru", color = Hud.Cyan, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                Spacer(Modifier.height(6.dp))
                Dim("Appka posílá dotazy na free AI modely a sama přepíná, když některý narazí na limit. Začni přidáním aspoň jednoho bezplatného API klíče – nejrychlejší je Groq nebo Gemini.")
                Spacer(Modifier.height(12.dp))
                HudButton("Přidat API klíč", { vm.go(Screen.KEYS) }, filled = true, modifier = Modifier.fillMaxWidth())
            } else {
                Text("Připraven", color = Hud.Cyan, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                Spacer(Modifier.height(6.dp))
                Dim("Napiš dotaz. V režimu AUTO router podle textu vybere řetězec (rychlé / kód / dlouhý text / uvažování) a při chybě potichu přejde na dalšího kandidáta.")
                Spacer(Modifier.height(6.dp))
                Dim("Klepnutím na čip vpravo nahoře přepneš AUTO → MANUÁL → COMPARE.")
            }
        }
    }
}

@Composable
private fun UserBubble(m: MessageEntity) {
    val photos = cz.darkwest.airouter.data.Images.split(m.images)
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.End) {
        if (photos.isNotEmpty()) MessagePhotos(photos)
        SelectionContainer {
            Text(
                m.content, color = Hud.Text, fontSize = 15.sp, lineHeight = 21.sp,
                modifier = Modifier.widthIn(max = 320.dp).border(1.dp, Hud.CyanFaint, RectangleShape)
                    .background(Hud.Cyan.copy(alpha = 0.06f)).padding(horizontal = 14.dp, vertical = 10.dp),
            )
        }
    }
}

@Composable
private fun AnswerPanel(vm: AppViewModel, m: MessageEntity, convRunning: Boolean, compact: Boolean = false) {
    val clip = LocalClipboardManager.current
    val streaming = m.status == MsgStatus.STREAMING && convRunning
    val activeMap by vm.active.collectAsStateWithLifecycle()
    val searching = streaming && activeMap[m.convId] == "web"
    val frame = when (m.status) {
        MsgStatus.ERROR -> Hud.Red
        MsgStatus.PARTIAL -> Hud.Yellow
        else -> Hud.CyanFaint
    }
    Column(Modifier.fillMaxWidth().hudFrame(frame, if (m.status == MsgStatus.ERROR) Hud.Red else Hud.Cyan).padding(14.dp)) {
        if (m.content.isNotEmpty()) SelectionContainer { MarkdownText(m.content) }
        else if (searching) HudLabel("▸ 🌐 hledám na webu…", Hud.Green, 12)
        else if (streaming) HudLabel("▸ přemýšlím…", Hud.CyanDim, 12)

        if (m.status == MsgStatus.ERROR && !streaming) {
            Spacer(Modifier.height(8.dp))
            Text(m.error ?: "Neznámá chyba", color = Hud.Red, fontSize = 13.sp, lineHeight = 18.sp)
        }
        if (m.status == MsgStatus.PARTIAL && !streaming) {
            Spacer(Modifier.height(8.dp))
            Text("Odpověď se přerušila${m.error?.let { " ($it)" } ?: ""}.", color = Hud.Yellow, fontSize = 13.sp)
        }
        Spacer(Modifier.height(10.dp))
        // metadata
        val meta = buildString {
            if (streaming) append("▸ STREAMUJI")
            else {
                if (m.provider != null) append("▸ ${ProviderId.of(m.provider)?.title?.uppercase() ?: m.provider}")
                if (m.model != null) append(" · ${m.model.substringAfterLast('/').uppercase()}")
                if (m.latencyMs != null) append(" · ${m.latencyMs} MS")
            }
        }
        if (meta.isNotBlank()) HudLabel(meta, Hud.CyanDim, 10)
        if (m.fallbackFrom != null && !streaming) HudLabel("↪ FALLBACK: ${m.fallbackFrom.uppercase()} → ${m.model?.substringAfterLast('/')?.uppercase()}", Hud.Yellow, 10)

        if (!streaming && !compact) {
            Spacer(Modifier.height(8.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.horizontalScroll(rememberScrollState())) {
                if (m.content.isNotBlank()) SmallAction("⛶ Číst", Hud.Green) { vm.openReader(m.content) }
                if (m.content.isNotBlank()) SmallAction("🔊 NAHLAS", Hud.Green) { vm.openReader(m.content, speak = true) }
                if (m.content.isNotBlank()) SmallAction("Kopírovat") { clip.setText(AnnotatedString(m.content)); vm.toast("Zkopírováno") }
                when (m.status) {
                    MsgStatus.ERROR -> SmallAction("Zkusit znovu", Hud.Red) { vm.retry(m.id) }
                    MsgStatus.PARTIAL -> {
                        SmallAction("Dokončit jiným modelem", Hud.Yellow) { vm.continueOther(m.id) }
                        SmallAction("Znovu", Hud.CyanDim) { vm.retry(m.id) }
                    }
                    else -> SmallAction("Znovu", Hud.CyanDim) { vm.retry(m.id) }
                }
            }
        }
    }
}

@Composable
private fun SmallAction(text: String, color: Color = Hud.Cyan, onClick: () -> Unit) {
    Box(Modifier.border(1.dp, color.copy(alpha = 0.6f), RectangleShape).clickable(onClick = onClick).padding(horizontal = 10.dp, vertical = 8.dp)) {
        HudLabel(text.uppercase(), color, 10)
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun ComparePanel(vm: AppViewModel, list: List<MessageEntity>) {
    val running by vm.running.collectAsStateWithLifecycle()
    val conv by vm.currentConv.collectAsStateWithLifecycle()
    val clip = LocalClipboardManager.current
    val pager = rememberPagerState { list.size }
    val scope = rememberCoroutineScope()
    Column(Modifier.fillMaxWidth()) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            list.forEachIndexed { i, m ->
                val on = pager.currentPage == i
                Box(
                    Modifier.weight(1f)
                        .background(if (on) Hud.Cyan.copy(alpha = 0.15f) else Color.Transparent)
                        .border(1.dp, if (on) Hud.Cyan else Hud.CyanFaint, RectangleShape)
                        .clickable { scope.launch { pager.animateScrollToPage(i) } }
                        .padding(8.dp),
                ) {
                    HudLabel(
                        "${if (m.selected) "★ " else ""}${('A' + i)} · ${m.model?.substringAfterLast('/')?.take(18) ?: "?"}",
                        if (on) Hud.Cyan else Hud.TextDim, 10,
                    )
                }
            }
        }
        Spacer(Modifier.height(6.dp))
        HorizontalPager(pager, Modifier.fillMaxWidth(), verticalAlignment = Alignment.Top, pageSpacing = 12.dp) { page ->
            val m = list[page]
            Column {
                AnswerPanel(vm, m, conv in running, compact = true)
                if (m.status != MsgStatus.STREAMING) {
                    Spacer(Modifier.height(6.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        if (!m.selected) SmallAction("Vybrat jako hlavní", Hud.Green) { vm.choose(m.id) }
                        else HudLabel("★ HLAVNÍ ODPOVĚĎ – navazuje se na ni", Hud.Green, 10, Modifier.padding(vertical = 8.dp))
                        if (m.content.isNotBlank()) SmallAction("⛶", Hud.Green) { vm.openReader(m.content) }
                        if (m.content.isNotBlank()) SmallAction("Kopírovat") { clip.setText(AnnotatedString(m.content)); vm.toast("Zkopírováno") }
                        if (m.status == MsgStatus.ERROR) SmallAction("Zkusit znovu", Hud.Red) { vm.retry(m.id) }
                    }
                }
            }
        }
    }
}
