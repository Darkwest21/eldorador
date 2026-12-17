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
    NVIDIA("NVIDIA", "NVIDIA", "https://integrate.api.nvidia.com/v1", "https://build.nvidia.com", 40, 1000, "UTC",
        "NVIDIA NIM, kolem 1000 dotazů denně (neověřeno)."),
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

/** Vysvětlení na obrazovce klíčů: proč je klíč potřeba, co přinese a jestli je zdarma. */
object KeyInfo {
    data class Info(val badge: String, val recommended: Boolean, val why: String, val gain: String, val price: String)

    fun of(p: ProviderId): Info = when (p) {
        ProviderId.GROQ -> Info("DOPORUČENO", true,
            "Groq podle klíče pozná, že dotazy posíláš ty, a hlídá ti bezplatné limity.",
            "Nejrychlejší odpovědi. Router ho používá hlavně na rychlé dotazy a kód.",
            "Zdarma, bez platební karty.")
        ProviderId.GEMINI -> Info("DOPORUČENO", true,
            "Google podle klíče počítá tvoji denní bezplatnou kvótu.",
            "Modely Gemini s obrovským kontextem – dlouhé texty, dokumenty a uvažování.",
            "Zdarma, bez karty, stačí Google účet.")
        ProviderId.OPENROUTER -> Info("VOLITELNÉ", false,
            "Jeden klíč otevře desítky bezplatných modelů od různých firem.",
            "Záloha, když ostatní narazí na limit, a modely, které jinde nejsou.",
            "Zdarma, ale jen asi 50 dotazů denně. Nic nedobíjej, appka bere jen modely :free.")
        ProviderId.CEREBRAS -> Info("VOLITELNÉ", false,
            "Bez klíče se k jejich modelům nedostaneš.",
            "Další velmi rychlá záloha ke Groqu s velkou denní kvótou.",
            "Může chtít platební kartu (neověřeno). Když ji chce, přeskoč – appka funguje i bez něj.")
        ProviderId.MISTRAL -> Info("VOLITELNÉ", false,
            "Bez klíče se k modelům Mistral nedostaneš.",
            "Další záloha, hlavně Codestral na programování.",
            "Free plán možná na API nestačí (neověřeno). Když bude chtít platbu, přeskoč.")
        ProviderId.NVIDIA -> Info("VOLITELNÉ", false,
            "Klíč odemkne katalog modelů hostovaných u NVIDIE.",
            "Další modely do zálohy (Nemotron, DeepSeek, Llama…).",
            "Zdarma, ale registrace často chce ověření telefonem a někdy zlobí.")
        ProviderId.CUSTOM -> Info("JEN POKUD MÁŠ", false,
            "Jen když máš jiný OpenAI-kompatibilní server, třeba vlastní AI doma.",
            "Připojení vlastního nebo jiného bezplatného endpointu.",
            "Běžně ho nepotřebuješ.")
    }
}
