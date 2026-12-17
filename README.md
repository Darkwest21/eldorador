# Eldorador

Bezplatný lokální AI router a multi-model klient pro Android (Kotlin + Jetpack Compose).
Žádný vlastní server, žádné předplatné – appka mluví přímo s free tiery
Groq, Gemini, OpenRouter (:free), Cerebras, Mistral, NVIDIA a libovolným OpenAI-kompatibilním endpointem.

## Co umí
- **Auto režim** – lokální klasifikace dotazu (rychlé / kód / dlouhý text / uvažování), volitelně přes AI s timeoutem 3,5 s
- **Tichý fallback** – při 429, 402/403/404, 5xx, timeoutu nebo prázdné odpovědi jde na dalšího kandidáta; u každé odpovědi vidíš, kdo odpověděl, fallback a latenci
- **Hlídání limitů** – vlastní počítadla RPM/RPD, „chladnutí“ po 429, reset podle časové zóny poskytovatele
- **Compare mode** – jeden dotaz dvěma modelům paralelně, výběr hlavní odpovědi
- **Streamování (SSE)**, Markdown, kopírování bloků kódu
- **Klíče šifrované Android Keystore** (AES-256-GCM), záloha appky vypnutá
- **Aktualizace z GitHub Releases** a **hlášení chyb** s kopírováním textu

## Build
Každý push do `main` sestaví podepsané APK přes GitHub Actions a vydá release `v1.0.<číslo buildu>`.
Text commitu se použije jako poznámky k verzi („Co je nového“ v appce).

Potřebné secrets (Settings → Secrets and variables → Actions):
- `KEYSTORE_B64` – podpisový klíč v base64
- `KEYSTORE_PASS` – heslo ke klíči (alias `airouter`)

**Podpisový klíč nikdy neměň** – jinak by Android odmítl aktualizaci přes starou verzi.
