package com.noop.ui

import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Autorenew
import androidx.compose.material.icons.filled.BatteryFull
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.noop.R
import kotlinx.coroutines.delay
import kotlin.math.roundToInt

/**
 * What the Today sync pill says. Kotlin twin of the Club 1964 iOS `SyncPillState`
 * (Strand/Screens/SyncPill.swift): pure, with every input passed in (one clock, [nowSec]), so the states
 * and the stale boundary are unit-tested without a strap (SyncPillStateTest).
 *
 * It reads the SAME `LiveState` facts, in the same order, as the existing sync readout ([SyncChipState]):
 * an offload in progress, then the active strap's last-sync stamp, then a 5/MG whose history sync is
 * experimental. So the pill cannot claim something that readout contradicts.
 */
internal sealed class SyncPillState {
    data class Syncing(val chunks: Int) : SyncPillState()
    data class Fresh(val lastSyncSec: Long) : SyncPillState()
    data class Stale(val lastSyncSec: Long) : SyncPillState()
    /** A 5/MG streaming live whose history offload is experimental and has not completed. */
    object ExperimentalLive : SyncPillState()
    object Never : SyncPillState()

    val isStale: Boolean get() = this is Stale
    val isSyncing: Boolean get() = this is Syncing

    companion object {
        /** Older than this, the pill turns amber (6 hours, as on iOS). */
        const val STALE_AFTER_SEC: Long = 6L * 3600L

        fun resolve(
            backfilling: Boolean,
            chunks: Int,
            lastSyncAtSec: Long?,
            experimental: Boolean = false,
            nowSec: Long,
        ): SyncPillState {
            if (backfilling) return Syncing(chunks)
            if (lastSyncAtSec != null && lastSyncAtSec > 0L) {
                // A future stamp (strap clock skew) reads as fresh; the "ago" text clamps it to "just now".
                return if (nowSec - lastSyncAtSec >= STALE_AFTER_SEC) Stale(lastSyncAtSec) else Fresh(lastSyncAtSec)
            }
            return if (experimental) ExperimentalLive else Never
        }
    }
}

/**
 * Coarse "how long ago" bucket for the pill text, pure so the boundaries are tested. Negative ages (a
 * stamp from the future) clamp to [JustNow], matching iOS `relativeAgo`.
 */
internal sealed class SyncAgo {
    object JustNow : SyncAgo()
    data class Minutes(val n: Int) : SyncAgo()
    data class Hours(val n: Int) : SyncAgo()
    data class Days(val n: Int) : SyncAgo()

    companion object {
        fun of(thenSec: Long, nowSec: Long): SyncAgo {
            val secs = (nowSec - thenSec).coerceAtLeast(0L)
            return when {
                secs < 60L -> JustNow
                secs < 3600L -> Minutes((secs / 60L).toInt())
                secs < 86_400L -> Hours((secs / 3600L).toInt())
                else -> Days((secs / 86_400L).toInt())
            }
        }
    }
}

/** The localized "ago" phrase for a [SyncAgo] bucket ("just now", "5 min ago", "2 h ago", "3 d ago"). */
internal fun syncAgoText(ago: SyncAgo): String = when (ago) {
    SyncAgo.JustNow -> uiString(R.string.club1964_ago_just_now)
    is SyncAgo.Minutes -> uiString(R.string.club1964_ago_minutes, ago.n)
    is SyncAgo.Hours -> uiString(R.string.club1964_ago_hours, ago.n)
    is SyncAgo.Days -> uiString(R.string.club1964_ago_days, ago.n)
}

/** The pill sentence for a state. [connected] only changes the stale hint: "pull to sync" is a promise
 *  only a connected strap can keep, so a disconnected one is told so instead. */
internal fun syncPillText(state: SyncPillState, strapName: String, nowSec: Long, connected: Boolean): String =
    when (state) {
        is SyncPillState.Syncing ->
            if (state.chunks > 0) {
                uiString(R.string.club1964_sync_syncing_chunks,
                    uiPlural(R.plurals.sync_chip_chunks_count, state.chunks, state.chunks), strapName)
            } else {
                uiString(R.string.club1964_sync_syncing, strapName)
            }
        is SyncPillState.Fresh ->
            uiString(R.string.club1964_sync_synced, syncAgoText(SyncAgo.of(state.lastSyncSec, nowSec)), strapName)
        is SyncPillState.Stale -> {
            val ago = syncAgoText(SyncAgo.of(state.lastSyncSec, nowSec))
            if (connected) uiString(R.string.club1964_sync_stale_pull, ago)
            else uiString(R.string.club1964_sync_stale_disconnected, ago)
        }
        SyncPillState.ExperimentalLive -> uiString(R.string.club1964_sync_experimental, strapName)
        SyncPillState.Never -> uiString(R.string.club1964_sync_never, strapName)
    }

/**
 * The Gold Night sync pill on Today: a glass capsule with a sync icon (green, amber when stale, pulsing
 * while an offload runs unless motion is reduced), the state text with the active device's name, and the
 * active device's own battery. Tapping opens Devices. Pull-to-sync stays on Today's list.
 *
 * Not drawn when the active device is neither the strap nor a ring with its own charge (#2208): every line
 * it could show would be a claim about a device nobody is wearing.
 */
@Composable
internal fun SyncPill(
    battery: HeaderBatteryDisplay.State,
    backfilling: Boolean,
    chunks: Int,
    lastSyncAtSec: Long?,
    historySyncExperimental: Boolean,
    connected: Boolean,
    strapName: String?,
    onOpenDevices: () -> Unit,
    modifier: Modifier = Modifier,
) {
    if (battery == HeaderBatteryDisplay.State.NotActiveDevice) return
    // One clock for the state and its text, refreshed each minute so "5 min ago" keeps moving.
    var nowSec by remember { mutableLongStateOf(System.currentTimeMillis() / 1000L) }
    LaunchedEffect(Unit) {
        while (true) {
            delay(60_000L)
            nowSec = System.currentTimeMillis() / 1000L
        }
    }
    val state = SyncPillState.resolve(
        backfilling = backfilling,
        chunks = chunks,
        lastSyncAtSec = lastSyncAtSec,
        experimental = historySyncExperimental,
        nowSec = nowSec,
    )
    val name = strapName?.takeIf { it.isNotBlank() } ?: uiString(R.string.club1964_your_strap)
    val text = syncPillText(state, name, nowSec, connected)
    val tint = if (state.isStale) Palette.dataStale else Palette.dataSync
    val opensDevices = uiString(R.string.club1964_opens_devices)
    val shape = RoundedCornerShape(50)
    Row(
        modifier = modifier
            .clip(shape)
            .background(Palette.surfaceRaised.copy(alpha = 0.72f))
            .border(1.dp, Palette.glassBorder, shape)
            .clickable(onClickLabel = opensDevices, onClick = onOpenDevices)
            .semantics(mergeDescendants = true) { contentDescription = text }
            .padding(horizontal = 12.dp, vertical = 7.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(7.dp),
    ) {
        SyncPillIcon(syncing = state.isSyncing, tint = tint)
        Text(
            text,
            style = NoopType.footnote,
            color = Palette.textPrimary,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.weight(1f, fill = false),
        )
        // Only the ACTIVE device's own charge (#2208): a disconnected strap's last reading is not a current
        // charge, so it is not shown.
        if (battery is HeaderBatteryDisplay.State.Charge) {
            Icon(
                Icons.Filled.BatteryFull,
                contentDescription = null,
                tint = Palette.textSecondary,
                modifier = Modifier.size(13.dp),
            )
            Text(
                uiString(R.string.l10n_today_screen_pct_roundtoint_05ba4549, battery.pct.roundToInt()),
                style = NoopType.footnote,
                color = Palette.textSecondary,
            )
        }
    }
}

/** The pill's sync glyph. Pulses only while syncing and only when [rememberPoseStill] allows it (system
 *  animations off, battery saver, or the in-app quiet-motion setting all pose it still, #909). */
@Composable
private fun SyncPillIcon(syncing: Boolean, tint: Color) {
    val still = rememberPoseStill()
    val alpha = if (syncing && !still) {
        val pulse = rememberInfiniteTransition()
        val a by pulse.animateFloat(
            initialValue = 1f,
            targetValue = 0.35f,
            animationSpec = infiniteRepeatable(tween(durationMillis = 900), RepeatMode.Reverse),
        )
        a
    } else {
        1f
    }
    Icon(
        Icons.Filled.Autorenew,
        contentDescription = null,
        tint = tint,
        modifier = Modifier.size(14.dp).alpha(alpha),
    )
}
