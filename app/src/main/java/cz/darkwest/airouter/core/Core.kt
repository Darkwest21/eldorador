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
