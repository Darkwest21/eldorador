package cz.darkwest.airouter.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.scrollBy
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.foundation.interaction.collectIsDraggedAsState
import kotlinx.coroutines.launch
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlinx.coroutines.delay
import kotlin.math.roundToInt

/** Čtečka přes celou obrazovku: větší písmo, automatické posouvání s nastavitelnou rychlostí. */
@Composable
fun ReaderScreen(vm: AppViewModel, text: String) {
    val s by vm.settings.collectAsStateWithLifecycle()
    val scroll = rememberScrollState()
    var playing by remember { mutableStateOf(false) }
    var showSpeed by remember { mutableStateOf(false) }
    val scale = s.readerScale
    val speed = s.readerSpeed
    val autoSpeak by vm.readerSpeak.collectAsStateWithLifecycle()
    var voice by remember { mutableStateOf(autoSpeak) }
    val parts = remember(text) { cz.darkwest.airouter.voice.SpeechText.chunks(text) }
    val speaking by vm.speaking.collectAsStateWithLifecycle()
    val idx by vm.speakIndex.collectAsStateWithLifecycle()
    var lastIdx by remember { mutableStateOf(0) }
    LaunchedEffect(idx) { if (idx >= 0) lastIdx = idx }
    LaunchedEffect(Unit) { if (autoSpeak) vm.speak(parts, 0) }

    val scope = rememberCoroutineScope()
    // Ruční posunutí prstem automatické posouvání zastaví.
    val dragged by scroll.interactionSource.collectIsDraggedAsState()
    LaunchedEffect(dragged) { if (dragged) playing = false }
    LaunchedEffect(playing, speed) {
        if (!playing) return@LaunchedEffect
        val density = 2.5f
        while (playing) {
            if (scroll.value >= scroll.maxValue) { playing = false; break }
            scroll.scrollBy(speed * density * 0.016f)
            delay(16)
        }
    }

    Box(Modifier.fillMaxSize().hudBackground().clickable(indication = null, interactionSource = remember { MutableInteractionSource() }) {}) {
        Column(Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.safeDrawing)) {
            Row(
                Modifier.fillMaxWidth().background(Hud.Bg.copy(alpha = 0.9f)).padding(horizontal = 6.dp, vertical = 6.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                RBtn("‹ ZPĚT") { vm.closeReader() }
                Spacer(Modifier.weight(1f))
                RBtn("A−") { vm.updateSettings { it.copy(readerScale = (it.readerScale - 0.1f).coerceAtLeast(0.8f)) } }
                RBtn("A+") { vm.updateSettings { it.copy(readerScale = (it.readerScale + 0.1f).coerceAtMost(2.6f)) } }
                if (voice) {
                    RBtn(if (speaking) "■" else "🔊", if (speaking) Hud.Yellow else Hud.Green) {
                        if (speaking) vm.stopSpeaking() else vm.speak(parts, if (lastIdx >= parts.lastIndex) 0 else lastIdx)
                    }
                } else {
                    RBtn(if (playing) "■ STOP" else "▶ START", if (playing) Hud.Yellow else Hud.Green) { playing = !playing }
                }
                RBtn(if (voice) "TEXT" else "🔊") { voice = !voice; playing = false; if (!voice) vm.stopSpeaking() }
                RBtn("⏱") { showSpeed = !showSpeed }
            }
            if (showSpeed) {
                Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp)) {
                    if (voice) {
                        HudSlider("Rychlost hlasu", "%.1f×".format(s.ttsRate), s.ttsRate, 0.5f..2.0f) { v ->
                            vm.updateSettings { it.copy(ttsRate = (v * 10).roundToInt() / 10f) }
                        }
                        Dim("Změna se projeví od další věty – klepni na ■ a 🔊.")
                    } else
                    HudSlider("Rychlost posouvání", "${speed.roundToInt()}", speed, 5f..150f) { v ->
                        vm.updateSettings { it.copy(readerSpeed = v) }
                    }
                    Dim("Pomalé čtení ← → rychlé čtení. Velikost písma: ${(scale * 100).roundToInt()} %")
                }
            }
            if (voice) {
                val ls = rememberLazyListState()
                LaunchedEffect(idx) { if (idx >= 0) ls.animateScrollToItem((idx - 1).coerceAtLeast(0)) }
                LazyColumn(
                    state = ls, modifier = Modifier.weight(1f).fillMaxWidth(),
                    contentPadding = PaddingValues(horizontal = 18.dp, vertical = 12.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    itemsIndexed(parts) { i, p ->
                        val on = i == idx
                        Text(
                            p, color = if (on) Hud.Bg else Hud.Text, fontSize = 15.sp * scale, lineHeight = 22.sp * scale,
                            modifier = Modifier.fillMaxWidth()
                                .background(if (on) Hud.Green else androidx.compose.ui.graphics.Color.Transparent)
                                .clickable { lastIdx = i; vm.speak(parts, i) }
                                .padding(horizontal = 6.dp, vertical = 4.dp),
                        )
                    }
                }
                Dim("Klepnutím na větu začneš číst od ní.", Modifier.padding(horizontal = 18.dp, vertical = 6.dp))
            } else
            Box(Modifier.weight(1f).fillMaxWidth()) {
                Box(
                    Modifier.fillMaxSize().verticalScroll(scroll)
                        .clickable(indication = null, interactionSource = remember { MutableInteractionSource() }) { if (playing) playing = false }
                        .padding(horizontal = 18.dp, vertical = 12.dp),
                ) {
                    MarkdownText(text, scale = scale)
                }
                // Při pauze velké tlačítko na pokračování; klepnutí do textu posouvání zastaví.
                if (!playing && scroll.maxValue > 0) {
                    Box(
                        Modifier.align(Alignment.BottomEnd).padding(18.dp).glow(Hud.Green, 12.dp)
                            .background(Hud.Bg).border(1.dp, Hud.Green, RectangleShape)
                            .clickable {
                                if (scroll.value >= scroll.maxValue) scope.launch { scroll.scrollTo(0) }
                                playing = true
                            }
                            .padding(horizontal = 18.dp, vertical = 14.dp),
                    ) {
                        Text(if (scroll.value >= scroll.maxValue) "↺ OD ZAČÁTKU" else "▶ POKRAČOVAT", color = Hud.Green, fontFamily = Hud.Mono, fontSize = 15.sp)
                    }
                }
            }
        }
    }
}

@Composable
private fun RBtn(t: String, color: androidx.compose.ui.graphics.Color = Hud.Cyan, onClick: () -> Unit) {
    Box(
        Modifier.padding(horizontal = 3.dp).border(1.dp, color.copy(alpha = 0.6f), RectangleShape)
            .clickable(onClick = onClick).padding(horizontal = 12.dp, vertical = 10.dp),
        contentAlignment = Alignment.Center,
    ) { Text(t, color = color, fontSize = 15.sp, fontFamily = Hud.Mono) }
}
