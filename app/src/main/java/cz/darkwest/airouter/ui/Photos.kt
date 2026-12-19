package cz.darkwest.airouter.ui

import android.graphics.BitmapFactory
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.core.content.FileProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import cz.darkwest.airouter.data.Images
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

/** Načte fotku zmenšenou na zhruba požadovanou velikost (šetří paměť). */
@Composable
private fun rememberPhoto(name: String, maxPx: Int): ImageBitmap? {
    val ctx = LocalContext.current
    val bmp by produceState<ImageBitmap?>(null, name, maxPx) {
        value = withContext(Dispatchers.IO) {
            runCatching {
                val f = Images.file(ctx, name)
                if (!f.exists()) return@runCatching null
                val o = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeFile(f.path, o)
                var s = 1
                while (maxOf(o.outWidth, o.outHeight) / (s * 2) >= maxPx) s *= 2
                BitmapFactory.decodeFile(f.path, BitmapFactory.Options().apply { inSampleSize = s })?.asImageBitmap()
            }.getOrNull()
        }
    }
    return bmp
}

@Composable
fun PhotoThumb(name: String, size: Dp, onClick: () -> Unit) {
    val img = rememberPhoto(name, 400)
    Box(
        Modifier.size(size).border(1.dp, Hud.CyanDim, RectangleShape).background(Hud.Cyan.copy(alpha = 0.05f)).clickable(onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        if (img != null) Image(img, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
        else Text("📷", fontSize = 18.sp, color = Hud.Muted)
    }
}

/** Fotka přes celou obrazovku, klepnutím zavřít. */
@Composable
fun PhotoViewer(name: String, onClose: () -> Unit) {
    Dialog(onClose, DialogProperties(usePlatformDefaultWidth = false)) {
        val img = rememberPhoto(name, 2000)
        Box(Modifier.fillMaxSize().background(Color.Black).clickable(onClick = onClose), contentAlignment = Alignment.Center) {
            if (img != null) Image(img, null, Modifier.fillMaxWidth(), contentScale = ContentScale.Fit)
            else Text("Fotka už není k dispozici", color = Hud.Muted)
            Text("✕", color = Hud.Cyan, fontSize = 26.sp, modifier = Modifier.align(Alignment.TopEnd).padding(18.dp))
        }
    }
}

/** Fotky u odeslaného dotazu. */
@Composable
fun MessagePhotos(names: List<String>) {
    var open by remember { mutableStateOf<String?>(null) }
    Row(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.padding(bottom = 6.dp)) {
        if (names.size == 1) {
            val img = rememberPhoto(names[0], 900)
            Box(Modifier.width(260.dp).border(1.dp, Hud.CyanDim, RectangleShape).clickable { open = names[0] }) {
                if (img != null) Image(img, null, Modifier.fillMaxWidth(), contentScale = ContentScale.FillWidth)
                else Box(Modifier.size(96.dp), contentAlignment = Alignment.Center) { Text("📷", color = Hud.Muted) }
            }
        } else names.forEach { n -> PhotoThumb(n, 96.dp) { open = n } }
    }
    open?.let { PhotoViewer(it) { open = null } }
}

/** Tlačítko 📎: galerie nebo fotoaparát. */
@Composable
fun AttachButton(vm: AppViewModel, size: Dp) {
    val ctx = LocalContext.current
    var menu by remember { mutableStateOf(false) }
    var shot by remember { mutableStateOf<Pair<Uri, File>?>(null) }
    val pick = rememberLauncherForActivityResult(ActivityResultContracts.PickMultipleVisualMedia(4)) { uris ->
        uris.forEach { vm.attach(it) }
    }
    val camera = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        val s = shot
        if (ok && s != null) vm.attach(s.first, deleteAfter = s.second) else s?.second?.delete()
        shot = null
    }
    Box {
        Box(
            Modifier.size(size).border(1.dp, Hud.CyanFaint, RectangleShape).clickable { menu = true },
            contentAlignment = Alignment.Center,
        ) { Text("📎", fontSize = 18.sp) }
        DropdownMenu(menu, { menu = false }, Modifier.background(Hud.Panel)) {
            DropdownMenuItem(text = { Text("🖼  Vybrat z galerie", color = Hud.Text) }, onClick = {
                menu = false
                pick.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
            })
            DropdownMenuItem(text = { Text("📷  Vyfotit", color = Hud.Text) }, onClick = {
                menu = false
                runCatching {
                    val dir = File(ctx.cacheDir, "camera").apply { mkdirs() }
                    val f = File(dir, "foto_${System.currentTimeMillis()}.jpg")
                    val uri = FileProvider.getUriForFile(ctx, "${ctx.packageName}.files", f)
                    shot = uri to f
                    camera.launch(uri)
                }.onFailure { vm.toast("Fotoaparát nejde otevřít") }
            })
        }
    }
}

private val quick = listOf(
    "Přelož do češtiny" to "Přelož veškerý text z fotky do češtiny. Zachovej členění.",
    "Přepiš text" to "Přepiš přesně všechen text z fotky (bez překladu).",
    "Popiš" to "Popiš stručně, co je na fotce.",
    "Vysvětli" to "Vysvětli mi jednoduše, co je na fotce a co to znamená.",
    "Najdi chybu" to "Podívej se na fotku a najdi chyby nebo problémy. Navrhni opravu.",
    "Spočítej / vyřeš" to "Vyřeš úlohu z fotky krok za krokem.",
)

/** Přiložené fotky nad polem pro dotaz + rychlé akce jedním klepnutím. */
@Composable
fun PendingPhotos(vm: AppViewModel, canSend: Boolean) {
    val pending by vm.pendingImages.collectAsStateWithLifecycle()
    val importing by vm.importing.collectAsStateWithLifecycle()
    if (pending.isEmpty() && importing == 0) return
    var open by remember { mutableStateOf<String?>(null) }
    Column(Modifier.fillMaxWidth().padding(start = 16.dp, end = 16.dp, top = 6.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            pending.forEach { n ->
                Box {
                    PhotoThumb(n, 64.dp) { open = n }
                    Box(
                        Modifier.align(Alignment.TopEnd).size(22.dp).background(Hud.Bg).border(1.dp, Hud.Red, RectangleShape)
                            .clickable { vm.removePending(n) },
                        contentAlignment = Alignment.Center,
                    ) { Text("✕", color = Hud.Red, fontSize = 12.sp, fontWeight = FontWeight.Bold) }
                }
            }
            if (importing > 0) HudLabel("⏳ načítám fotku…", Hud.CyanDim, 11)
        }
        if (pending.isNotEmpty()) {
            Spacer(Modifier.height(6.dp))
            Row(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState())) {
                quick.forEach { (label, prompt) ->
                    Box(
                        Modifier.padding(end = 6.dp).border(1.dp, if (canSend) Hud.Green else Hud.CyanFaint, RectangleShape)
                            .clickable(enabled = canSend) { vm.send(prompt) }.padding(horizontal = 10.dp, vertical = 8.dp),
                    ) { Text(label, color = if (canSend) Hud.Green else Hud.Muted, fontSize = 12.sp) }
                }
            }
            Dim("Klepni na akci, nebo napiš vlastní pokyn a odešli ➤.")
        }
    }
    open?.let { PhotoViewer(it) { open = null } }
}
