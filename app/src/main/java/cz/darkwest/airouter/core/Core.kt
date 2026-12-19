package cz.darkwest.airouter.core

/** Kategorie dotazů, podle kterých router vybírá řetězec modelů. */
enum class Category(val label: String, val short: String) {
    FAST("Rychlé", "FAST"),
    CODE("Kód", "CODE"),
    LONG_CONTEXT("Dlouhý text", "LONG"),
    REASONING("Uvažování", "REASON");
}

enum class Mode(val label: String) { AUTO("AUTO"), MANUAL("MANUÁL"), COMPARE("COMPARE") }

/**
 * Poskytovatelé s OpenAI-kompatibilním API. Limity jsou výchozí odhady pro free tier
 * (uživatel si je může upravit na obrazovce Limity).
 */
enum class ProviderId(
    val title: String,
    val short: String,
    val baseUrl: String,
    val keyUrl: String,
    val defRpm: Int,
    val defRpd: Int,
    val resetZone: String,
    val note: String,
) {
    GROQ("Groq", "GROQ", "https://api.groq.com/openai/v1", "https://console.groq.com/keys", 30, 1000, "UTC",
        "Velmi rychlý. Limity platí pro celou organizaci, další klíč ze stejného účtu nepomůže."),
    GEMINI("Gemini", "GEMINI", "https://generativelanguage.googleapis.com/v1beta/openai", "https://aistudio.google.com/apikey", 10, 250, "America/Los_Angeles",
        "Obrovský kontext. Kvóta se počítá na projekt, denní reset v 9:00 našeho času (v zimě)."),
    OPENROUTER("OpenRouter", "OR", "https://openrouter.ai/api/v1", "https://openrouter.ai/keys", 20, 50, "UTC",
        "Jen modely :free. Bez nákupu kreditů 50 dotazů denně, proto je v řetězcích až na konci."),
    CEREBRAS("Cerebras", "CEREB", "https://api.cerebras.ai/v1", "https://cloud.cerebras.ai", 30, 14400, "UTC",
        "Velmi rychlý, zhruba milion tokenů denně zdarma."),
    MISTRAL("Mistral", "MISTR", "https://api.mistral.ai/v1", "https://console.mistral.ai/api-keys", 60, 0, "UTC",
        "Plán Experiment zdarma, 1 dotaz za sekundu. Data z free plánu může použít k tréninku."),
    NVIDIA("NVIDIA", "NVIDIA", "https://integrate.api.nvidia.com/v1", "https://build.nvidia.com/settings/api-keys", 40, 1000, "UTC",
        "NVIDIA NIM, kolem 1000 dotazů denně (neověřeno)."),
    COHERE("Cohere", "COHERE", "https://api.cohere.ai/compatibility/v1", "https://dashboard.cohere.com/api-keys", 20, 33, "UTC",
        "Trial klíč zdarma: asi 1000 dotazů za měsíc (≈33 denně), 20 za minutu."),
    POLLINATIONS("Pollinations", "POLLI", "https://gen.pollinations.ai/v1", "https://enter.pollinations.ai", 10, 0, "UTC",
        "Komunitní open-source služba s bezplatným klíčem. Limity se mění (neověřeno)."),
    CUSTOM("Vlastní", "CUSTOM", "", "", 30, 0, "UTC",
        "Libovolný OpenAI-kompatibilní endpoint, adresu zadáš níže.");

    companion object {
        fun of(name: String?): ProviderId? = entries.firstOrNull { it.name == name }
    }
}

/** Předvolby system promptu. */
object Presets {
    data class Preset(val id: String, val label: String, val prompt: String)

    val all = listOf(
        Preset("NONE", "Bez", ""),
        Preset("CODE", "Kód", "Jsi zkušený programátor. Odpovídej česky. Kód piš kompletní a funkční v blocích ``` s uvedeným jazykem, bez zbytečných řečí kolem."),
        Preset("SHORT", "Stručně", "Odpovídej česky, co nejstručněji a věcně. Žádné úvody ani shrnutí navíc."),
        Preset("ANALYSIS", "Analýza", "Odpovídej česky. Problém rozeber krok za krokem, uveď předpoklady, varianty a jasný závěr. Co nevíš jistě, označ jako neověřené."),
        Preset("CREATIVE", "Kreativa", "Odpovídej česky, kreativně, živě a s nápady navíc."),
        Preset("CUSTOM", "Vlastní", ""),
    )

    fun byId(id: String) = all.firstOrNull { it.id == id } ?: all.first()
}

/** Vysvětlení na obrazovce klíčů: proč je klíč potřeba, co přinese, jestli je zdarma a jak ho získat. */
object KeyInfo {
    data class Info(
        val badge: String, val recommended: Boolean, val why: String, val gain: String, val price: String,
        val steps: List<String>,
    )

    fun of(p: ProviderId): Info = when (p) {
        ProviderId.GROQ -> Info("DOPORUČENO", true,
            "Groq podle klíče pozná, že dotazy posíláš ty, a hlídá ti bezplatné limity.",
            "Nejrychlejší odpovědi. Router ho používá hlavně na rychlé dotazy a kód.",
            "Zdarma, bez platební karty.",
            listOf("Klepni na Získat klíč a přihlas se (Google účet nebo e-mail).",
                "Na stránce API Keys dej Create API Key.",
                "Napiš libovolný název a dej Submit.",
                "Klíč (začíná gsk_) hned zkopíruj – Groq ho ukáže jen jednou.",
                "Vrať se sem, dej Vložit a Uložit."))
        ProviderId.GEMINI -> Info("DOPORUČENO", true,
            "Google podle klíče počítá tvoji denní bezplatnou kvótu.",
            "Modely Gemini s obrovským kontextem – dlouhé texty, dokumenty a uvažování.",
            "Zdarma, bez karty, stačí Google účet.",
            listOf("Klepni na Získat klíč a přihlas se Google účtem.",
                "Dej Create API key. Projekt nech výchozí (nováčkům ho AI Studio založí samo).",
                "Klíč zkopíruj.",
                "Vrať se sem, dej Vložit a Uložit."))
        ProviderId.OPENROUTER -> Info("VOLITELNÉ", false,
            "Jeden klíč otevře desítky bezplatných modelů od různých firem.",
            "Záloha, když ostatní narazí na limit, a modely, které jinde nejsou.",
            "Zdarma, ale jen asi 50 dotazů denně. Nic nedobíjej, appka bere jen modely :free.",
            listOf("Nejjednodušší: dole klepni na Přihlásit přes OpenRouter, klíč se uloží sám.",
                "Ručně: Získat klíč → zaregistruj se (Google, GitHub nebo e-mail).",
                "V nastavení otevři Keys a vytvoř nový klíč.",
                "Zkopíruj ho, vrať se sem, dej Vložit a Uložit."))
        ProviderId.CEREBRAS -> Info("VOLITELNÉ", false,
            "Bez klíče se k jejich modelům nedostaneš.",
            "Další velmi rychlá záloha ke Groqu s velkou denní kvótou.",
            "Kredit 5 $ chce platební kartu. Když nechceš kartu dávat, přeskoč – appka funguje i bez něj.",
            listOf("Klepni na Získat klíč a zaregistruj se.",
                "V levém menu otevři API Keys a vytvoř klíč.",
                "Zkopíruj ho, vrať se sem, dej Vložit a Uložit."))
        ProviderId.MISTRAL -> Info("VOLITELNÉ", false,
            "Bez klíče se k modelům Mistral nedostaneš.",
            "Další záloha, hlavně Codestral na programování.",
            "Free plán možná na API nestačí (neověřeno). Když bude chtít platbu, přeskoč.",
            listOf("Klepni na Získat klíč a zaregistruj se.",
                "V API Keys dej Create new key a pojmenuj ho.",
                "Klíč hned zkopíruj – ukáže se jen jednou.",
                "Vlož ho sem. Když pak dotazy končí chybou 402, free plán nestačí – klíč smaž."))
        ProviderId.NVIDIA -> Info("VOLITELNÉ", false,
            "Klíč odemkne katalog modelů hostovaných u NVIDIE.",
            "Další modely do zálohy (Nemotron, DeepSeek, Llama…).",
            "Zdarma, ale chce ověření e-mailu i telefonu a někdy zlobí.",
            listOf("Klepni na Získat klíč a přihlas se nebo založ NVIDIA účet.",
                "Ověř e-mail a zadej telefonní číslo – bez ověření klíč nedostaneš.",
                "Na stránce API Keys dej Generate API Key (klíč začíná nvapi-).",
                "Zkopíruj ho a vlož sem. Když stránka hlásí „API Access Unavailable“, napiš na help@build.nvidia.com."))
        ProviderId.COHERE -> Info("VOLITELNÉ", false,
            "Cohere dá každému účtu zdarma zkušební (Trial) klíč.",
            "Modely Command – další záloha hlavně na češtinu a shrnutí.",
            "Zdarma, bez karty, ale jen asi 1000 dotazů za měsíc a není pro komerční použití.",
            listOf("Klepni na Získat klíč a zaregistruj se (e-mail, Google nebo GitHub).",
                "V API Keys najdeš hotový Trial key – zkopíruj ho.",
                "Vrať se sem, dej Vložit a Uložit."))
        ProviderId.POLLINATIONS -> Info("VOLITELNÉ", false,
            "Novější verze služby už bez klíče nefunguje.",
            "Komunitní služba s několika modely zdarma – další záloha.",
            "Zdarma, bez karty. Postup ani limity jsem neověřil, malý projekt může mít výpadky.",
            listOf("Klepni na Získat klíč a přihlas se (neověřeno, čím přesně).",
                "Vytvoř klíč a zkopíruj ho.",
                "Vrať se sem, dej Vložit a Uložit."))
        ProviderId.CUSTOM -> Info("JEN POKUD MÁŠ", false,
            "Jen když máš jiný OpenAI-kompatibilní server, třeba vlastní AI doma.",
            "Připojení vlastního nebo jiného bezplatného endpointu.",
            "Běžně ho nepotřebuješ.",
            listOf("Zadej adresu endpointu končící /v1 a klíč, který ti dal ten server."))
    }
}

/** Které modely vidí obrázky (podle názvu – API to většinou neříkají). */
object Vision {
    private val geminiNo = listOf("tts", "embedding", "imagen", "image-generation", "-image", "live", "native-audio", "aqa", "veo")

    fun ok(p: ProviderId, model: String): Boolean {
        val id = model.lowercase()
        fun has(vararg k: String) = k.any { it in id }
        return when (p) {
            ProviderId.GEMINI -> (has("gemini") || Regex("gemma-[3-9]").containsMatchIn(id)) && geminiNo.none { it in id }
            ProviderId.GROQ -> has("llama-4", "vision", "-vl")
            ProviderId.MISTRAL -> has("pixtral-12b")  // small/medium teď chtějí předplatné (402)
            ProviderId.OPENROUTER, ProviderId.NVIDIA -> has("vl", "vision", "gemma-3", "llama-4", "gemini", "pixtral", "mistral-small-3", "multimodal", "phi-4-multimodal")
            ProviderId.COHERE -> has("vision")
            else -> false
        }
    }

    /** Pořadí pro fotky: nejlepší čtení textu a překlad nahoře. */
    fun score(p: ProviderId, model: String): Int {
        val id = model.lowercase()
        fun has(vararg k: String) = k.any { it in id }
        var sc = when {
            p == ProviderId.GEMINI && has("flash") && !has("lite") -> 100
            p == ProviderId.GEMINI && has("gemma") -> 76
            p == ProviderId.GEMINI && has("pro") -> 85
            p == ProviderId.GEMINI && has("lite") -> 80
            has("maverick") -> 78
            has("scout") -> 74
                        has("qwen") && has("vl") -> 68
            has("mistral-small") -> 62
            has("gemma-3") -> 55
            else -> 45
        }
        Regex("""(\d+(?:\.\d+)?)""").find(id.substringAfter("gemini-", ""))?.value?.toDoubleOrNull()?.let { if (p == ProviderId.GEMINI) sc += (it * 2).toInt() }
        if (has("preview", "exp")) sc -= 3
        return sc
    }
}
