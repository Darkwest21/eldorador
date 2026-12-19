package cz.darkwest.airouter.router

import cz.darkwest.airouter.core.Category
import cz.darkwest.airouter.data.MessageEntity
import cz.darkwest.airouter.data.MsgStatus
import cz.darkwest.airouter.net.ChatMsg
import kotlin.math.max
import kotlin.math.min

/** Odhad tokenů bez tokenizéru. Čeština má víc tokenů na znak, proto opatrně ~3 znaky = 1 token. */
object Tokens {
    fun of(s: String?): Int = ((s?.length ?: 0) / 3.0).toInt() + 1
    fun of(list: List<ChatMsg>): Int = list.sumOf { of(it.content) + 4 }
}

/** Okamžitá lokální klasifikace – nic nestojí, nespotřebuje kvótu. */
object Heuristic {
    private val codeWords = listOf(
        "kód", "skript", "script", "funkci", "funkce", "program", "regex", "python", "kotlin", "javascript",
        "typescript", "powershell", "exception", "stack trace", "kompil", "compile", "docker", "routeros", "mikrotik",
    )
    private val codeShortRx = Regex("""(?i)(?<![\p{L}])(api|sql|css|html|json|yaml|bash|bug|debug|git|java|kod|c\+\+|c#|php|/ip)(?![\p{L}])""")
    private val codeRx = Regex("""\b(fun|def|class|import|function|select|const|return|public|private|void|async|await|var|val)\b""")
    private val reasonWords = listOf(
        "proč", "vysvětli", "dokaž", "spočítej", "vypočítej", "krok za krokem", "analyz", "porovnej",
        "rozhodni", "zhodnoť", "úvah", "logick", "matemat", "odvoď", "pravděpodob", "strategi", "výhody a nevýhody",
    )
    private val mathRx = Regex("""\d+\s*[*/^×÷]\s*\d+|\b\d+\s*%""")

    fun classify(text: String): Category {
        val t = text.lowercase()
        if (text.length > 6000) return Category.LONG_CONTEXT
        if ("```" in text || codeRx.containsMatchIn(text) || codeShortRx.containsMatchIn(text) || codeWords.any { it in t }) return Category.CODE
        if (reasonWords.any { it in t } || mathRx.containsMatchIn(t)) return Category.REASONING
        if (text.length > 2500) return Category.LONG_CONTEXT
        return Category.FAST
    }

    fun parseLlm(answer: String): Category? {
        val a = answer.uppercase()
        return when {
            "LONG" in a -> Category.LONG_CONTEXT
            "REASON" in a -> Category.REASONING
            "CODE" in a -> Category.CODE
            "FAST" in a -> Category.FAST
            else -> null
        }
    }
}

/**
 * Sestaví kontext pro model: jednotné role, sloučení sousedních zpráv stejné role,
 * jedna system zpráva na začátku a oříznutí nejstarších zpráv, aby se vešly do kontextu modelu.
 */
object ContextBuilder {
    fun build(
        history: List<MessageEntity>, system: String?, contextLength: Int, maxTokens: Int,
        images: (MessageEntity) -> List<String> = { emptyList() },
    ): List<ChatMsg> {
        val usable = history.filter {
            it.role == "user" ||
                (it.role == "assistant" && it.selected && it.content.isNotBlank() &&
                    (it.status == MsgStatus.OK || it.status == MsgStatus.PARTIAL))
        }
        // fotky posíláme jen u posledních 3 dotazů – na doplňující otázky k fotce stačí, víc by zbytečně žralo limit
        val withImg = usable.filter { it.role == "user" && !it.images.isNullOrBlank() }.takeLast(3).map { it.id }.toSet()
        val merged = mutableListOf<ChatMsg>()
        for (m in usable) {
            val imgs = if (m.id in withImg) images(m) else emptyList()
            val last = merged.lastOrNull()
            if (last != null && last.role == m.role) merged[merged.lastIndex] = ChatMsg(m.role, last.content + "\n\n" + m.content, last.images + imgs)
            else merged += ChatMsg(m.role, m.content, imgs)
        }
        while (merged.isNotEmpty() && merged.first().role != "user") merged.removeAt(0)

        val ctx = if (contextLength <= 0) 8192 else min(contextLength, 200_000)
        val budget = max(1500, ctx - maxTokens - 400 - Tokens.of(system))
        val out = ArrayDeque<ChatMsg>()
        var used = 0
        var dropped = false
        for (m in merged.asReversed()) {
            val t = Tokens.of(m.content) + 4 + m.images.size * 1100
            if (used + t > budget) {
                if (out.isEmpty()) {
                    val keepChars = max(800, (budget - used) * 3)
                    out.addFirst(m.copy(content = "…" + m.content.takeLast(keepChars)))
                }
                dropped = true
                break
            }
            out.addFirst(m)
            used += t
        }
        while (out.isNotEmpty() && out.first().role != "user") out.removeFirst()

        val sys = buildString {
            if (!system.isNullOrBlank()) append(system)
            if (dropped) {
                if (isNotEmpty()) append("\n\n")
                append("(Starší část konverzace byla kvůli délce vynechána.)")
            }
        }
        val res = mutableListOf<ChatMsg>()
        if (sys.isNotBlank()) res += ChatMsg("system", sys)
        res += out
        return res
    }
}
