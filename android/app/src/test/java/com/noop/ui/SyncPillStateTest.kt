package com.noop.ui

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The Club 1964 Today sync pill's decision, pinned without a strap. Same cases as the iOS
 * `SyncPillStateTests` twin: syncing wins, a stamp at least six hours old is stale, a future stamp
 * (strap clock skew) is fresh, and with no stamp the 5/MG experimental case beats "never".
 */
class SyncPillStateTest {

    private val now = 1_800_000_000L

    @Test
    fun `an offload in progress reads as syncing even with a recent stamp`() {
        val s = SyncPillState.resolve(backfilling = true, chunks = 4, lastSyncAtSec = now - 60, nowSec = now)
        assertEquals(SyncPillState.Syncing(4), s)
        assertTrue(s.isSyncing)
        assertFalse(s.isStale)
    }

    @Test
    fun `a recent stamp is fresh`() {
        assertEquals(
            SyncPillState.Fresh(now - 120),
            SyncPillState.resolve(backfilling = false, chunks = 0, lastSyncAtSec = now - 120, nowSec = now),
        )
    }

    @Test
    fun `the stale boundary is exactly six hours`() {
        val justUnder = now - SyncPillState.STALE_AFTER_SEC + 1
        val atBoundary = now - SyncPillState.STALE_AFTER_SEC
        assertEquals(SyncPillState.Fresh(justUnder),
            SyncPillState.resolve(backfilling = false, chunks = 0, lastSyncAtSec = justUnder, nowSec = now))
        val stale = SyncPillState.resolve(backfilling = false, chunks = 0, lastSyncAtSec = atBoundary, nowSec = now)
        assertEquals(SyncPillState.Stale(atBoundary), stale)
        assertTrue(stale.isStale)
    }

    @Test
    fun `a future stamp from strap clock skew reads as fresh`() {
        assertEquals(
            SyncPillState.Fresh(now + 300),
            SyncPillState.resolve(backfilling = false, chunks = 0, lastSyncAtSec = now + 300, nowSec = now),
        )
    }

    @Test
    fun `no stamp is never, unless the history sync is experimental`() {
        assertEquals(SyncPillState.Never,
            SyncPillState.resolve(backfilling = false, chunks = 0, lastSyncAtSec = null, nowSec = now))
        assertEquals(SyncPillState.Never,
            SyncPillState.resolve(backfilling = false, chunks = 0, lastSyncAtSec = 0L, nowSec = now))
        assertEquals(SyncPillState.ExperimentalLive,
            SyncPillState.resolve(backfilling = false, chunks = 0, lastSyncAtSec = null, experimental = true, nowSec = now))
    }

    @Test
    fun `a real stamp beats the experimental flag`() {
        assertEquals(
            SyncPillState.Fresh(now - 60),
            SyncPillState.resolve(backfilling = false, chunks = 0, lastSyncAtSec = now - 60, experimental = true, nowSec = now),
        )
    }

    @Test
    fun `ago buckets clamp the future and step at minute, hour and day`() {
        assertEquals(SyncAgo.JustNow, SyncAgo.of(now + 500, now))
        assertEquals(SyncAgo.JustNow, SyncAgo.of(now - 59, now))
        assertEquals(SyncAgo.Minutes(1), SyncAgo.of(now - 60, now))
        assertEquals(SyncAgo.Minutes(59), SyncAgo.of(now - 3599, now))
        assertEquals(SyncAgo.Hours(1), SyncAgo.of(now - 3600, now))
        assertEquals(SyncAgo.Hours(23), SyncAgo.of(now - 86_399, now))
        assertEquals(SyncAgo.Days(1), SyncAgo.of(now - 86_400, now))
    }
}
