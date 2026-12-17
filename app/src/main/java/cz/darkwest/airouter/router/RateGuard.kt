package cz.darkwest.airouter.router

import cz.darkwest.airouter.core.ProviderId
import cz.darkwest.airouter.data.LimitDao
import cz.darkwest.airouter.data.LimitEntity
import cz.darkwest.airouter.data.LogDao
import cz.darkwest.airouter.data.RequestLogEntity
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.update
import java.time.ZoneId
import java.time.ZonedDateTime

enum class Level { OK, NEAR, FULL }

data class ProviderUsage(
    val provider: ProviderId,
    val rpmUsed: Int,
    val rpm: Int,
    val rpdUsed: Int,
    val rpd: Int,
    val tokensToday: Int,
    val cooldownUntil: Long,
    val resetAt: Long,
) {
    val level: Level
        get() {
            val now = System.currentTimeMillis()
            if (cooldownUntil > now) return Level.FULL
            if (rpm in 1..rpmUsed || rpd in 1..rpdUsed) return Level.FULL
            val near = (rpm > 0 && rpmUsed >= rpm * 0.8) || (rpd > 0 && rpdUsed >= rpd * 0.8)
            return if (near) Level.NEAR else Level.OK
        }
}

/** Lokální hlídač limitů: počítá vlastní požadavky a drží „chladnutí“ po chybě 429. */
class RateGuard(private val logs: LogDao, private val limits: LimitDao) {
    private val cd = MutableStateFlow<Map<String, Long>>(emptyMap())
    val cooldowns: StateFlow<Map<String, Long>> = cd
    private val since = System.currentTimeMillis() - 26 * 3600_000L

    fun cooldown(key: String, until: Long) = cd.update { it + (key to until) }

    fun cooldownUntil(p: ProviderId, model: String?): Long {
        val m = cd.value
        return maxOf(m[p.name] ?: 0L, if (model != null) m["${p.name}|$model"] ?: 0L else 0L)
    }

    suspend fun record(p: ProviderId, model: String, tokens: Int, ok: Boolean) =
        logs.insert(RequestLogEntity(provider = p.name, modelId = model, ts = System.currentTimeMillis(), tokens = tokens, ok = ok))

    suspend fun limitFor(p: ProviderId): Pair<Int, Int> =
        limits.get(p.name)?.let { it.rpm to it.rpd } ?: (p.defRpm to p.defRpd)

    suspend fun setLimit(p: ProviderId, rpm: Int, rpd: Int) = limits.upsert(LimitEntity(p.name, rpm, rpd))

    fun dayStart(p: ProviderId, now: Long = System.currentTimeMillis()): Long {
        val zone = ZoneId.of(p.resetZone)
        return ZonedDateTime.ofInstant(java.time.Instant.ofEpochMilli(now), zone)
            .toLocalDate().atStartOfDay(zone).toInstant().toEpochMilli()
    }

    fun nextReset(p: ProviderId): Long {
        val zone = ZoneId.of(p.resetZone)
        val now = System.currentTimeMillis()
        return ZonedDateTime.ofInstant(java.time.Instant.ofEpochMilli(now), zone)
            .toLocalDate().plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()
    }

    suspend fun level(p: ProviderId): Level {
        val now = System.currentTimeMillis()
        val (rpm, rpd) = limitFor(p)
        val m = logs.countSince(p.name, now - 60_000)
        val d = logs.countSince(p.name, dayStart(p, now))
        return ProviderUsage(p, m, rpm, d, rpd, 0, cooldownUntil(p, null), 0).level
    }

    suspend fun prune() = logs.prune(System.currentTimeMillis() - 3 * 24 * 3600_000L)

    private val ticker = flow { while (true) { emit(Unit); delay(5000) } }

    val usage: Flow<List<ProviderUsage>> = combine(logs.since(since), limits.all(), cd, ticker) { l, lim, cdm, _ ->
        val now = System.currentTimeMillis()
        val limMap = lim.associateBy { it.provider }
        ProviderId.entries.map { p ->
            val mine = l.filter { it.provider == p.name }
            val start = dayStart(p, now)
            val today = mine.filter { it.ts >= start }
            val provCd = maxOf(cdm[p.name] ?: 0L, 0L)
            ProviderUsage(
                provider = p,
                rpmUsed = mine.count { it.ts >= now - 60_000 },
                rpm = limMap[p.name]?.rpm ?: p.defRpm,
                rpdUsed = today.size,
                rpd = limMap[p.name]?.rpd ?: p.defRpd,
                tokensToday = today.sumOf { it.tokens },
                cooldownUntil = provCd,
                resetAt = nextReset(p),
            )
        }
    }
}
