package cz.darkwest.airouter.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.scrollBy
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsDraggedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import cz.darkwest.airouter.voice.SpeechText
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.roundToInt

/**
 * Čtečka přes celou obrazovku se dvěma režimy:
 * 📖 TEXT – velké písmo a automatické posouvání,
 * 🔊 HLAS – přehrávač jako u audioknihy: věty se zvýrazňují, svítí i právě čtené slovo.
 */
@Composable
fun ReaderScreen(vm: AppViewModel, text: String) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val autoSpeak by vm.readerSpeak.collectAsStateWithLifecycle()
    var voice by remember { mutableStateOf(autoSpeak) }

    Box(Modifier.fillMaxSize().hudBackground().clickable(indication = null, interactionSource = remember { MutableInteractionSource() }) {}) {
        Column(Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.safeDrawing)) {
            Row(
                Modifier.fillMaxWidth().background(Hud.Bg.copy(alpha = 0.92f)).padding(horizontal = 6.dp, vertical = 6.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                RBtn("‹") { vm.closeReader() }
                Spacer(Modifier.width(4.dp))
                ModeTab("📖 TEXT", !voice) { if (voice) { vm.stopSpeaking(); voice = false } }
                ModeTab("🔊 HLAS", voice) { voice = true }
                Spacer(Modifier.weight(1f))
                RBtn("A−") { vm.updateSettings { it.copy(readerScale = (it.readerScale - 0.1f).coerceAtLeast(0.8f)) } }
                RBtn("A+") { vm.updateSettings { it.copy(readerScale = (it.readerScale + 0.1f).coerceAtMost(2.6f)) } }
            }
            if (voice) VoicePlayer(vm, text, s.readerScale, autoSpeak) else TextReader(vm, text, s.readerScale, s.readerSpeed)
        }
    }
}

@Composable
private fun ModeTab(t: String, on: Boolean, onClick: () -> Unit) {
    Box(
        Modifier.padding(horizontal = 3.dp)
            .then(if (on) Modifier.glow(Hud.Green, 8.dp).background(Hud.Green.copy(alpha = 0.18f)) else Modifier)
            .border(1.dp, if (on) Hud.Green else Hud.CyanFaint, RectangleShape)
            .clickable(onClick = onClick).padding(horizontal = 12.dp, vertical = 10.dp),
    ) { Text(t, color = if (on) Hud.Green else Hud.TextDim, fontSize = 13.sp, fontFamily = Hud.Mono, fontWeight = FontWeight.Bold) }
}

// =====================================================================  📖 TEXT

@Composable
private fun androidx.compose.foundation.layout.ColumnScope.TextReader(vm: AppViewModel, text: String, scale: Float, speed: Float) {
    val scroll = rememberScrollState()
    val scope = rememberCoroutineScope()
    var playing by remember { mutableStateOf(false) }
    var showSpeed by remember { mutableStateOf(false) }
    val dragged by scroll.interactionSource.collectIsDraggedAsState()
    LaunchedEffect(dragged) { if (dragged) playing = false }
    LaunchedEffect(playing, speed) {
        if (!playing) return@LaunchedEffect
        while (playing) {
            if (scroll.value >= scroll.maxValue) { playing = false; break }
            scroll.scrollBy(speed * 2.5f * 0.016f)
            delay(16)
        }
    }
    Row(Modifier.fillMaxWidth().padding(horizontal = 10.dp), verticalAlignment = Alignment.CenterVertically) {
        RBtn(if (playing) "■ STOP" else "▶ POSOUVAT", if (playing) Hud.Yellow else Hud.Green) { playing = !playing }
        RBtn("⏱ ${speed.roundToInt()}") { showSpeed = !showSpeed }
    }
    if (showSpeed) {
        Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp)) {
            HudSlider("Rychlost posouvání", "${speed.roundToInt()}", speed, 5f..150f) { v -> vm.updateSettings { it.copy(readerSpeed = v) } }
        }
    }
    Box(Modifier.weight(1f).fillMaxWidth()) {
        Box(
            Modifier.fillMaxSize().verticalScroll(scroll)
                .clickable(indication = null, interactionSource = remember { MutableInteractionSource() }) { if (playing) playing = false }
                .padding(horizontal = 18.dp, vertical = 12.dp),
        ) { MarkdownText(text, scale = scale) }
        if (!playing && scroll.maxValue > 0) {
            val end = scroll.value >= scroll.maxValue
            Box(
                Modifier.align(Alignment.BottomEnd).padding(18.dp).glow(Hud.Green, 12.dp)
                    .background(Hud.Bg).border(1.dp, Hud.Green, RectangleShape)
                    .clickable { if (end) scope.launch { scroll.scrollTo(0) }; playing = true }
                    .padding(horizontal = 18.dp, vertical = 14.dp),
            ) { Text(if (end) "↺ OD ZAČÁTKU" else "▶ POKRAČOVAT", color = Hud.Green, fontFamily = Hud.Mono, fontSize = 15.sp) }
        }
    }
}

// =====================================================================  🔊 HLAS

@Composable
private fun androidx.compose.foundation.layout.ColumnScope.VoicePlayer(vm: AppViewModel, text: String, scale: Float, autoStart: Boolean) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val parts = remember(text) { SpeechText.parts(text) }
    val speaking by vm.speaking.collectAsStateWithLifecycle()
    val idx by vm.speakIndex.collectAsStateWithLifecycle()
    val word by vm.speakWord.collectAsStateWithLifecycle()
    var pos by remember { mutableStateOf(0) }          // kde jsme skončili (pro pokračování)
    var follow by remember { mutableStateOf(true) }    // sledovat čtenou větu
    var panel by remember { mutableStateOf(false) }    // nastavení hlasu
    val ls = rememberLazyListState()
    val dragged by ls.interactionSource.collectIsDraggedAsState()

    LaunchedEffect(idx) { if (idx >= 0) pos = idx }
    LaunchedEffect(Unit) { if (autoStart && parts.isNotEmpty()) vm.speak(parts, 0) }
    LaunchedEffect(dragged) { if (dragged && speaking) follow = false }
    LaunchedEffect(idx, follow) { if (follow && idx >= 0) ls.animateScrollToItem((idx - 1).coerceAtLeast(0)) }
    val paused by vm.premiumPaused.collectAsStateWithLifecycle()
    val preparing by vm.premiumPreparing.collectAsStateWithLifecycle()
    val engine by vm.premiumEngine.collectAsStateWithLifecycle()

    fun play(from: Int) { follow = true; vm.speak(parts, from.coerceIn(0, (parts.size - 1).coerceAtLeast(0))) }

    if (parts.isEmpty()) {
        Dim("Tahle odpověď neobsahuje nic ke čtení.", Modifier.padding(20.dp))
        return
    }

    // ---- text s větami
    Box(Modifier.weight(1f).fillMaxWidth()) {
        LazyColumn(
            state = ls, modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(start = 18.dp, end = 18.dp, top = 12.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            itemsIndexed(parts) { i, p ->
                val on = i == idx && speaking
                val done = speaking && i < idx
                val styled = buildAnnotatedString {
                    val w = word
                    if (on && w != null && w.first in 0..p.text.length && w.second in w.first..p.text.length) {
                        append(p.text.substring(0, w.first))
                        withStyle(SpanStyle(background = Hud.Yellow.copy(alpha = 0.85f), color = Hud.Bg)) { append(p.text.substring(w.first, w.second)) }
                        append(p.text.substring(w.second))
                    } else append(p.text)
                }
                Text(
                    styled,
                    color = when { on -> Hud.Text; done -> Hud.TextDim.copy(alpha = 0.6f); else -> Hud.Text },
                    fontSize = (if (p.heading) 17.sp else 15.sp) * scale,
                    lineHeight = (if (p.heading) 24.sp else 22.sp) * scale,
                    fontWeight = if (p.heading) FontWeight.Bold else FontWeight.Normal,
                    modifier = Modifier.fillMaxWidth()
                        .then(
                            if (on) Modifier.background(Hud.Green.copy(alpha = 0.14f))
                                .drawBehind { drawLine(Hud.Green, Offset(0f, 0f), Offset(0f, size.height), 8f) }
                            else Modifier
                        )
                        .clickable { pos = i; play(i) }
                        .padding(start = 10.dp, end = 6.dp, top = 5.dp, bottom = if (p.pauseAfter >= 400) 12.dp else 5.dp),
                )
            }
        }
        if (!follow && speaking) {
            Box(
                Modifier.align(Alignment.BottomCenter).padding(10.dp).background(Hud.Bg).border(1.dp, Hud.Green, RectangleShape)
                    .clickable { follow = true }.padding(horizontal = 14.dp, vertical = 8.dp),
            ) { Text("↧ SLEDOVAT ČTENÍ", color = Hud.Green, fontFamily = Hud.Mono, fontSize = 13.sp) }
        }
    }

    // ---- přehrávač
    val total = parts.size
    val cur = if (idx >= 0) idx else pos
    val remainingChars = parts.drop(cur).sumOf { it.text.length }
    val remainingSec = (remainingChars / (14f * s.ttsRate)).roundToInt()
    Column(
        Modifier.fillMaxWidth().background(Hud.Bg.copy(alpha = 0.95f))
            .drawBehind { drawLine(Hud.CyanFaint, Offset(0f, 0f), Offset(size.width, 0f), 2f) }
            .padding(horizontal = 16.dp, vertical = 10.dp),
    ) {
        Bar((cur + if (speaking) 1 else 0) / total.toFloat(), Hud.Green)
        Spacer(Modifier.height(6.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            HudLabel(
                when {
                    preparing -> "⏳ PŘIPRAVUJI HLAS…"
                    speaking && engine.isNotBlank() && s.ttsEngine != cz.darkwest.airouter.voice.Tts.PHONE ->
                        "🎙 ${cz.darkwest.airouter.voice.Tts.label(engine).uppercase()} · VĚTA ${cur + 1}/$total"
                    else -> "VĚTA ${cur + 1} / $total"
                },
                if (preparing) Hud.Yellow else Hud.TextDim, 11, Modifier.weight(1f),
            )
            HudLabel(if (remainingSec >= 60) "ZBÝVÁ ~${remainingSec / 60} MIN ${remainingSec % 60} S" else "ZBÝVÁ ~$remainingSec S", Hud.TextDim, 11)
        }
        Spacer(Modifier.height(8.dp))
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly, verticalAlignment = Alignment.CenterVertically) {
            RoundBtn("⏮", 52) { play(cur - 1) }
            RoundBtn(if (speaking && !paused) "❚❚" else "▶", 72, if (speaking && !paused) Hud.Yellow else Hud.Green) {
                when {
                    speaking && !paused -> vm.pauseSpeaking()
                    speaking && paused -> vm.resumeSpeaking()
                    else -> play(if (pos >= total - 1 && idx < 0 && pos > 0) 0 else pos)
                }
            }
            RoundBtn("⏭", 52) { play(cur + 1) }
        }
        Spacer(Modifier.height(8.dp))
        Row(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()), verticalAlignment = Alignment.CenterVertically) {
            listOf(0.8f, 1.0f, 1.2f, 1.4f, 1.7f, 2.0f).forEach { r ->
                val on = (s.ttsRate * 10).roundToInt() == (r * 10).roundToInt()
                Box(
                    Modifier.padding(end = 6.dp).border(1.dp, if (on) Hud.Green else Hud.CyanFaint, RectangleShape)
                        .background(if (on) Hud.Green.copy(alpha = 0.15f) else Color.Transparent)
                        .clickable { vm.updateSettings { it.copy(ttsRate = r) } }.padding(horizontal = 10.dp, vertical = 8.dp),
                ) { Text("%.1f×".format(r), color = if (on) Hud.Green else Hud.TextDim, fontFamily = Hud.Mono, fontSize = 12.sp) }
            }
            Box(
                Modifier.border(1.dp, if (panel) Hud.Cyan else Hud.CyanFaint, RectangleShape).clickable { panel = !panel; vm.refreshVoices() }
                    .padding(horizontal = 10.dp, vertical = 8.dp),
            ) { Text("⚙ HLAS", color = Hud.Cyan, fontFamily = Hud.Mono, fontSize = 12.sp) }
        }
        if (panel) VoicePanel(vm)
    }
}

@Composable
fun VoicePanel(vm: AppViewModel) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val voices by vm.voices.collectAsStateWithLifecycle()
    val active by vm.activeVoice.collectAsStateWithLifecycle()
    Column(Modifier.fillMaxWidth().padding(top = 10.dp)) {
        HudSlider("Výška hlasu", "%.1f".format(s.ttsPitch), s.ttsPitch, 0.6f..1.6f) { v ->
            vm.updateSettings { it.copy(ttsPitch = (v * 10).roundToInt() / 10f) }
        }
        HudLabel("◢ ČESKÉ HLASY V TELEFONU", Hud.CyanDim, 11)
        Spacer(Modifier.height(4.dp))
        if (voices.isEmpty()) Dim("Načítám… Když se nic neobjeví, stáhni český hlas v Nastavení telefonu → Převod textu na řeč.")
        voices.forEach { v ->
            val on = v.name == (s.ttsVoice.ifBlank { active })
            Row(
                Modifier.fillMaxWidth().padding(vertical = 2.dp)
                    .border(1.dp, if (on) Hud.Green else Hud.CyanFaint, RectangleShape)
                    .clickable { vm.previewVoice(v.name) }.padding(horizontal = 10.dp, vertical = 9.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(v.label, color = if (on) Hud.Green else Hud.Text, fontSize = 13.sp, modifier = Modifier.weight(1f))
                Text(if (on) "✓" else "▶ zkusit", color = if (on) Hud.Green else Hud.CyanDim, fontFamily = Hud.Mono, fontSize = 12.sp)
            }
        }
        Spacer(Modifier.height(4.dp))
        Dim("Online hlasy znějí přirozeněji, ale potřebují internet. Offline fungují všude.")
    }
}

@Composable
private fun RoundBtn(t: String, size: Int, color: Color = Hud.Cyan, onClick: () -> Unit) {
    Box(
        Modifier.size(size.dp)
            .background(color.copy(alpha = if (size > 60) 0.18f else 0.06f), CircleShape)
            .border(1.5.dp, color, CircleShape).clickable(onClick = onClick),
        contentAlignment = Alignment.Center,
    ) { Text(t, color = color, fontSize = if (size > 60) 26.sp else 20.sp) }
}

@Composable
private fun RBtn(t: String, color: Color = Hud.Cyan, onClick: () -> Unit) {
    Box(
        Modifier.padding(horizontal = 3.dp).border(1.dp, color.copy(alpha = 0.6f), RectangleShape)
            .clickable(onClick = onClick).padding(horizontal = 12.dp, vertical = 10.dp),
        contentAlignment = Alignment.Center,
    ) { Text(t, color = color, fontSize = 15.sp, fontFamily = Hud.Mono) }
}
