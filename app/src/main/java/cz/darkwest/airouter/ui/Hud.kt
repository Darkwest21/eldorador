package cz.darkwest.airouter.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import cz.darkwest.airouter.router.Level

/** Paleta designu B1 – Hologram HUD. */
object Hud {
    val Bg = Color(0xFF010B10)
    val Panel = Color(0xFF00141C)
    val PanelHi = Color(0xFF062530)
    val Code = Color(0xFF00060A)
    val Cyan = Color(0xFF00E5FF)
    val CyanDim = Color(0xFF5FD4E3)
    val CyanFaint = Color(0x5900E5FF)
    val Line = Color(0x4000E5FF)
    val Text = Color(0xFFD9FBFF)
    val TextDim = Color(0xFF8FB8C0)
    val Muted = Color(0xFF5FA8B3)
    val Green = Color(0xFF3FFFA8)
    val Yellow = Color(0xFFFFD23F)
    val Red = Color(0xFFFF5A5A)
    val Mono = FontFamily.Monospace

    fun level(l: Level) = when (l) {
        Level.OK -> Green
        Level.NEAR -> Yellow
        Level.FULL -> Red
    }
}

val hudColors = darkColorScheme(
    primary = Hud.Cyan, onPrimary = Hud.Bg, secondary = Hud.CyanDim, background = Hud.Bg, onBackground = Hud.Text,
    surface = Hud.Panel, onSurface = Hud.Text, surfaceVariant = Hud.PanelHi, onSurfaceVariant = Hud.TextDim,
    error = Hud.Red, outline = Hud.CyanFaint,
)

@Composable
fun HudTheme(content: @Composable () -> Unit) = MaterialTheme(colorScheme = hudColors, content = content)

/** Statické pozadí: jemná záře nahoře + rastr řádků jako na displeji. */
fun Modifier.hudBackground() = this
    .background(Hud.Bg)
    .drawBehind {
        drawRect(Brush.radialGradient(listOf(Color(0x2E00E5FF), Color.Transparent), center = Offset(size.width / 2, 0f), radius = size.width))
        var y = 0f
        val step = 3.dp.toPx()
        while (y < size.height) {
            drawLine(Color(0x0D00E5FF), Offset(0f, y), Offset(size.width, y), 1f)
            y += step
        }
    }

/** Rámeček panelu se zvýrazněnými rohy. */
fun Modifier.hudFrame(color: Color = Hud.CyanFaint, corners: Color? = Hud.Cyan, bg: Color = Hud.Panel.copy(alpha = 0.75f)) = this
    .background(bg)
    .border(1.dp, color, RectangleShape)
    .drawBehind {
        if (corners != null) {
            val l = 12.dp.toPx(); val w = 2.dp.toPx()
            drawLine(corners, Offset(0f, 0f), Offset(l, 0f), w)
            drawLine(corners, Offset(0f, 0f), Offset(0f, l), w)
            drawLine(corners, Offset(size.width, size.height), Offset(size.width - l, size.height), w)
            drawLine(corners, Offset(size.width, size.height), Offset(size.width, size.height - l), w)
        }
    }

/** Neonová záře kolem prvku – kreslí se jen ven, uvnitř nic nezatmaví. */
fun Modifier.glow(color: Color, radius: Dp = 10.dp) = this.drawBehind {
    val r = radius.toPx() * 0.6f
    val steps = 5
    for (i in 1..steps) {
        val sOff = r * i / steps
        drawRect(
            color.copy(alpha = 0.16f * (steps - i + 1) / steps),
            topLeft = Offset(-sOff, -sOff),
            size = Size(size.width + 2 * sOff, size.height + 2 * sOff),
            style = Stroke(width = r / steps + 0.5f),
        )
    }
}

@Composable
fun HudLabel(text: String, color: Color = Hud.CyanDim, size: Int = 11, modifier: Modifier = Modifier) =
    Text(text, modifier = modifier, color = color, fontFamily = Hud.Mono, fontSize = size.sp, letterSpacing = 1.sp)

@Composable
fun SectionTitle(text: String, modifier: Modifier = Modifier) =
    HudLabel("◢ ${text.uppercase()}", Hud.CyanDim, 12, modifier.padding(top = 18.dp, bottom = 8.dp))

@Composable
fun HudButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    color: Color = Hud.Cyan,
    filled: Boolean = false,
    enabled: Boolean = true,
) {
    val c = if (enabled) color else Hud.Muted
    Box(
        modifier
            .defaultMinSize(minHeight = 44.dp)
            .then(if (filled && enabled) Modifier.glow(c, 12.dp) else Modifier)
            .background(if (filled) c.copy(alpha = 0.2f) else Color.Transparent)
            .border(1.dp, c, RectangleShape)
            .clickable(enabled = enabled, onClick = onClick)
            .padding(horizontal = 14.dp, vertical = 10.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(text.uppercase(), color = c, fontFamily = Hud.Mono, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, letterSpacing = 1.sp)
    }
}

@Composable
fun HudChip(text: String, color: Color, active: Boolean = false, struck: Boolean = false, modifier: Modifier = Modifier, onClick: (() -> Unit)? = null) {
    Box(
        modifier
            .then(if (active) Modifier.glow(color, 10.dp) else Modifier)
            .background(if (active) color.copy(alpha = 0.18f) else Hud.Bg.copy(alpha = 0.6f))
            .border(1.dp, if (active) color else color.copy(alpha = 0.45f), RectangleShape)
            .then(if (onClick != null) Modifier.clickable(onClick = onClick) else Modifier)
            .padding(horizontal = 8.dp, vertical = 6.dp),
    ) {
        Text(
            text, color = color, fontFamily = Hud.Mono, fontSize = 11.sp,
            fontWeight = if (active) FontWeight.Bold else FontWeight.Normal,
            textDecoration = if (struck) TextDecoration.LineThrough else null, maxLines = 1,
        )
    }
}

@Composable
fun Bar(fraction: Float, color: Color, modifier: Modifier = Modifier) {
    Box(modifier.fillMaxWidth().height(3.dp).background(Color(0x1AFFFFFF))) {
        Box(Modifier.fillMaxWidth(fraction.coerceIn(0f, 1f)).height(3.dp).glow(color, 4.dp).background(color))
    }
}

@Composable
fun HudField(
    value: String,
    onChange: (String) -> Unit,
    placeholder: String,
    modifier: Modifier = Modifier,
    singleLine: Boolean = true,
    password: Boolean = false,
    number: Boolean = false,
    minLines: Int = 1,
    maxLines: Int = if (singleLine) 1 else 6,
) {
    BasicTextField(
        value = value,
        onValueChange = onChange,
        modifier = modifier,
        singleLine = singleLine,
        minLines = minLines,
        maxLines = maxLines,
        textStyle = TextStyle(color = Hud.Text, fontFamily = Hud.Mono, fontSize = 14.sp),
        cursorBrush = SolidColor(Hud.Cyan),
        visualTransformation = if (password) PasswordVisualTransformation() else VisualTransformation.None,
        keyboardOptions = if (number) KeyboardOptions(keyboardType = KeyboardType.Number) else KeyboardOptions.Default,
        decorationBox = { inner ->
            Box(
                Modifier
                    .fillMaxWidth()
                    .defaultMinSize(minHeight = 46.dp)
                    .background(Hud.Panel.copy(alpha = 0.85f))
                    .border(1.dp, Hud.CyanFaint, RectangleShape)
                    .padding(horizontal = 12.dp, vertical = 12.dp),
                contentAlignment = Alignment.CenterStart,
            ) {
                if (value.isEmpty()) Text(placeholder, color = Hud.Muted, fontFamily = Hud.Mono, fontSize = 14.sp)
                inner()
            }
        },
    )
}

@Composable
fun HudSwitchRow(title: String, sub: String?, checked: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().clickable { onChange(!checked) }.padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text(title, color = Hud.Text, fontSize = 15.sp)
            if (sub != null) Text(sub, color = Hud.TextDim, fontSize = 12.sp)
        }
        Spacer(Modifier.width(12.dp))
        Switch(
            checked = checked, onCheckedChange = onChange,
            colors = SwitchDefaults.colors(
                checkedThumbColor = Hud.Bg, checkedTrackColor = Hud.Cyan,
                uncheckedThumbColor = Hud.Muted, uncheckedTrackColor = Hud.Panel, uncheckedBorderColor = Hud.CyanFaint,
            ),
        )
    }
}

@Composable
fun HudSlider(title: String, valueText: String, value: Float, range: ClosedFloatingPointRange<Float>, steps: Int = 0, onChange: (Float) -> Unit) {
    Column(Modifier.fillMaxWidth()) {
        Row(Modifier.fillMaxWidth()) {
            Text(title, color = Hud.Text, fontSize = 15.sp, modifier = Modifier.weight(1f))
            HudLabel(valueText, Hud.Cyan, 13)
        }
        Slider(
            value = value, onValueChange = onChange, valueRange = range, steps = steps,
            colors = SliderDefaults.colors(thumbColor = Hud.Cyan, activeTrackColor = Hud.Cyan, inactiveTrackColor = Hud.CyanFaint),
        )
    }
}

@Composable
fun <T> Segmented(options: List<Pair<T, String>>, selected: T, onSelect: (T) -> Unit, modifier: Modifier = Modifier) {
    Row(modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        options.forEach { (v, label) ->
            val on = v == selected
            Box(
                Modifier
                    .weight(1f)
                    .defaultMinSize(minHeight = 40.dp)
                    .then(if (on) Modifier.glow(Hud.Cyan, 8.dp) else Modifier)
                    .background(if (on) Hud.Cyan.copy(alpha = 0.18f) else Hud.Panel.copy(alpha = 0.7f))
                    .border(1.dp, if (on) Hud.Cyan else Hud.CyanFaint, RectangleShape)
                    .clickable { onSelect(v) }
                    .padding(vertical = 10.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text(label.uppercase(), color = if (on) Hud.Cyan else Hud.TextDim, fontFamily = Hud.Mono, fontSize = 11.sp, maxLines = 1)
            }
        }
    }
}

@Composable
fun Panel(modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    Column(modifier.fillMaxWidth().hudFrame().padding(14.dp)) { content() }
}

@Composable
fun Dim(text: String, modifier: Modifier = Modifier) = Text(text, color = Hud.TextDim, fontSize = 13.sp, modifier = modifier, lineHeight = 18.sp)
