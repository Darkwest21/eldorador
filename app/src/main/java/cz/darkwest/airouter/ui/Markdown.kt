package cz.darkwest.airouter.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withLink
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

sealed interface MdBlock {
    data class Para(val text: String) : MdBlock
    data class Code(val lang: String, val code: String) : MdBlock
    data class Head(val level: Int, val text: String) : MdBlock
    data class Bullet(val marker: String, val text: String) : MdBlock
    data class Quote(val text: String) : MdBlock
}

private val headRx = Regex("""^(#{1,4})\s+(.*)""")
private val bulletRx = Regex("""^\s*([-*•]|\d+[.)])\s+(.*)""")
private val inlineRx = Regex("""`([^`]+)`|\*\*(.+?)\*\*|__(.+?)__|(?<![*\w])\*(?!\s)(.+?)(?<!\s)\*(?!\*)""")

/** Jednoduchý, rychlý a robustní parser – zvládne i nedopsaný blok kódu během streamování. */
fun parseMarkdown(src: String): List<MdBlock> {
    val out = mutableListOf<MdBlock>()
    val lines = src.split('\n')
    val para = StringBuilder()
    fun flush() {
        if (para.isNotBlank()) out += MdBlock.Para(para.toString().trim())
        para.setLength(0)
    }
    var i = 0
    while (i < lines.size) {
        val l = lines[i]
        val t = l.trimStart()
        when {
            t.startsWith("```") -> {
                flush()
                val lang = t.removePrefix("```").trim()
                val sb = StringBuilder()
                i++
                while (i < lines.size && !lines[i].trimStart().startsWith("```")) {
                    if (sb.isNotEmpty()) sb.append('\n')
                    sb.append(lines[i]); i++
                }
                out += MdBlock.Code(lang, sb.toString())
            }
            headRx.matches(l) -> {
                flush()
                val m = headRx.find(l)!!
                out += MdBlock.Head(m.groupValues[1].length, m.groupValues[2])
            }
            bulletRx.matches(l) -> {
                flush()
                val m = bulletRx.find(l)!!
                val mk = m.groupValues[1].let { if (it[0].isDigit()) it else "•" }
                out += MdBlock.Bullet(mk, m.groupValues[2])
            }
            t.startsWith(">") -> {
                flush()
                out += MdBlock.Quote(t.removePrefix(">").trim())
            }
            l.isBlank() -> flush()
            else -> {
                if (para.isNotEmpty()) para.append('\n')
                para.append(l)
            }
        }
        i++
    }
    flush()
    return out
}

private val linkRx = Regex("""\[([^\]\n]+)]\((https?://[^)\s]+)\)|https?://[^\s)\]>]+""")
private val linkStyle = androidx.compose.ui.text.TextLinkStyles(
    SpanStyle(color = Hud.Cyan, textDecoration = androidx.compose.ui.text.style.TextDecoration.Underline)
)

/** Odkazy (i [text](url)) jsou klikací a otevřou se v hlavním prohlížeči. */
private fun AnnotatedString.Builder.appendLinked(t: String) {
    var last = 0
    for (m in linkRx.findAll(t)) {
        append(t.substring(last, m.range.first))
        val url = (m.groupValues[2].ifEmpty { m.value }).trimEnd('.', ',', ';', ':')
        val label = m.groupValues[1].ifEmpty { url }
        withLink(androidx.compose.ui.text.LinkAnnotation.Url(url, linkStyle)) { append(label) }
        if (m.groupValues[2].isEmpty() && url.length < m.value.length) append(m.value.substring(url.length))
        last = m.range.last + 1
    }
    append(t.substring(last))
}

fun inlineMd(s: String): AnnotatedString = buildAnnotatedString {
    var last = 0
    for (m in inlineRx.findAll(s)) {
        appendLinked(s.substring(last, m.range.first))
        val g = m.groupValues
        when {
            g[1].isNotEmpty() -> withStyle(SpanStyle(fontFamily = Hud.Mono, background = Hud.Code, color = Hud.Cyan)) { append(" ${g[1]} ") }
            g[2].isNotEmpty() -> withStyle(SpanStyle(fontWeight = FontWeight.Bold, color = Hud.Text)) { append(g[2]) }
            g[3].isNotEmpty() -> withStyle(SpanStyle(fontWeight = FontWeight.Bold, color = Hud.Text)) { append(g[3]) }
            g[4].isNotEmpty() -> withStyle(SpanStyle(fontStyle = FontStyle.Italic)) { append(g[4]) }
        }
        last = m.range.last + 1
    }
    appendLinked(s.substring(last))
}

@Composable
fun MarkdownText(text: String, modifier: Modifier = Modifier, scale: Float = 1f) {
    val blocks = remember(text) { parseMarkdown(text) }
    Column(modifier, verticalArrangement = Arrangement.spacedBy(8.dp)) {
        blocks.forEach { b ->
            when (b) {
                is MdBlock.Para -> Text(inlineMd(b.text), color = Hud.Text, fontSize = 15.sp * scale, lineHeight = 22.sp * scale)
                is MdBlock.Head -> Text(
                    inlineMd(b.text), color = Hud.Cyan, fontWeight = FontWeight.Bold,
                    fontSize = when (b.level) { 1 -> 20.sp; 2 -> 18.sp; else -> 16.sp } * scale,
                )
                is MdBlock.Bullet -> Row {
                    Text(b.marker, color = Hud.Cyan, fontSize = 15.sp * scale, fontFamily = Hud.Mono)
                    Spacer(Modifier.width(8.dp))
                    Text(inlineMd(b.text), color = Hud.Text, fontSize = 15.sp * scale, lineHeight = 22.sp * scale)
                }
                is MdBlock.Quote -> Text(
                    inlineMd(b.text), color = Hud.TextDim, fontSize = 14.sp * scale, fontStyle = FontStyle.Italic,
                    modifier = Modifier.drawBehind { drawLine(Hud.CyanFaint, Offset(0f, 0f), Offset(0f, size.height), 6f) }.padding(start = 10.dp),
                )
                is MdBlock.Code -> CodeBlock(b.lang, b.code, scale)
            }
        }
    }
}

@Composable
fun CodeBlock(lang: String, code: String, scale: Float = 1f) {
    val clip = LocalClipboardManager.current
    Column(
        Modifier
            .fillMaxWidth()
            .background(Hud.Code)
            .drawBehind { drawLine(Hud.Cyan, Offset(0f, 0f), Offset(0f, size.height), 4f) },
    ) {
        Row(Modifier.fillMaxWidth().padding(start = 10.dp, end = 4.dp)) {
            HudLabel(lang.ifBlank { "kód" }.uppercase(), Hud.Muted, 10, Modifier.padding(top = 8.dp).weight(1f))
            Box(Modifier.clickable { clip.setText(AnnotatedString(code)) }.padding(horizontal = 10.dp, vertical = 8.dp)) {
                HudLabel("KOPÍROVAT", Hud.Cyan, 10)
            }
        }
        Box(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()).padding(start = 10.dp, end = 10.dp, bottom = 10.dp)) {
            Text(code, color = Color7DF9FF, fontFamily = Hud.Mono, fontSize = 12.5.sp * scale, lineHeight = 18.sp * scale, softWrap = false)
        }
    }
}

private val Color7DF9FF = androidx.compose.ui.graphics.Color(0xFF7DF9FF)
