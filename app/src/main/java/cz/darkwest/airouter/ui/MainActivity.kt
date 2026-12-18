package cz.darkwest.airouter.ui

import android.content.Intent
import android.os.Bundle
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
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
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle

class MainActivity : ComponentActivity() {
    private val vm: AppViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        handleIntent(intent)
        setContent { HudTheme { AppRoot(vm) } }
    }

    override fun onResume() {
        super.onResume()
        vm.autoCheck()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(i: Intent?) {
        val data = i?.data ?: return
        if (data.scheme == "airouter" && data.host == "oauth") vm.handleOAuth(data)
    }
}

@Composable
fun AppRoot(vm: AppViewModel) {
    val screen by vm.screen.collectAsStateWithLifecycle()
    val busy by vm.busy.collectAsStateWithLifecycle()
    val ctx = LocalContext.current

    LaunchedEffect(Unit) {
        vm.toast.collect { Toast.makeText(ctx, it, Toast.LENGTH_LONG).show() }
    }
    val readerOpen by vm.readerText.collectAsStateWithLifecycle()
    BackHandler(enabled = screen != Screen.CHAT && readerOpen == null) { vm.back() }
    BackHandler(enabled = readerOpen != null) { vm.closeReader() }

    Box(Modifier.fillMaxSize().hudBackground()) {
        Column(Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.safeDrawing)) {
            Box(Modifier.weight(1f).fillMaxWidth()) {
                when (screen) {
                    Screen.CHAT -> ChatScreen(vm)
                    Screen.ROUTER -> RouterScreen(vm)
                    Screen.LIMITS -> LimitsScreen(vm)
                    Screen.SETTINGS -> SettingsScreen(vm)
                    Screen.KEYS -> KeysScreen(vm)
                    Screen.MODELS -> ModelsScreen(vm)
                    Screen.HISTORY -> HistoryScreen(vm)
                    Screen.REPORT -> ReportScreen(vm)
                    Screen.CHANGELOG -> ChangelogScreen(vm)
                }
            }
            if (screen.isTab) BottomNav(screen) { vm.go(it) }
        }
        val reader by vm.readerText.collectAsStateWithLifecycle()
        reader?.let { ReaderScreen(vm, it) }
        if (busy != null) {
            Row(
                Modifier.align(Alignment.TopCenter).padding(top = 64.dp).hudFrame(Hud.Cyan, null, Hud.Bg.copy(alpha = 0.95f))
                    .padding(horizontal = 16.dp, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                CircularProgressIndicator(Modifier.size(16.dp), color = Hud.Cyan, strokeWidth = 2.dp)
                Spacer(Modifier.size(10.dp))
                HudLabel(busy.orEmpty(), Hud.Cyan, 12)
            }
        }
    }
}

@Composable
fun BottomNav(current: Screen, onGo: (Screen) -> Unit) {
    Row(Modifier.fillMaxWidth().background(Hud.Bg.copy(alpha = 0.9f)).padding(bottom = 4.dp)) {
        listOf(Screen.CHAT, Screen.ROUTER, Screen.LIMITS).forEach { s ->
            val on = s == current
            Box(
                Modifier.weight(1f).clickable { onGo(s) }.padding(vertical = 14.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    s.title.uppercase(), color = if (on) Hud.Cyan else Hud.Muted, fontSize = 13.sp,
                    fontWeight = FontWeight.Bold, letterSpacing = 2.sp,
                )
                if (on) Box(Modifier.align(Alignment.TopCenter).padding(horizontal = 28.dp).fillMaxWidth().height(2.dp).glow(Hud.Cyan, 6.dp).background(Hud.Cyan))
            }
        }
    }
}

/** Hlavička vnořených obrazovek se šipkou zpět. */
@Composable
fun SubHeader(title: String, onBack: () -> Unit, action: (@Composable () -> Unit)? = null) {
    Row(Modifier.fillMaxWidth().padding(horizontal = 6.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(48.dp).clickable(onClick = onBack), contentAlignment = Alignment.Center) {
            Text("‹", color = Hud.Cyan, fontSize = 30.sp)
        }
        Text(
            title.uppercase(), color = Hud.Cyan, fontSize = 18.sp, fontWeight = FontWeight.Bold, letterSpacing = 3.sp,
            modifier = Modifier.weight(1f),
        )
        action?.invoke()
    }
}
