import XCTest
@testable import Strand

/// Pins the Today sync pill: syncing wins, a strap with no stamp says "Not synced yet", the 6-hour
/// stale boundary, and a future (clock-skewed) stamp reads "just now" rather than stale or negative.
final class SyncPillStateTests: XCTestCase {
    let now: TimeInterval = 1_800_000_000

    func testSyncingWins() {
        XCTAssertEqual(SyncPillState.resolve(backfilling: true, chunks: 3, lastSyncedAt: now - 99_999, now: now),
                       .syncing(chunks: 3))
    }

    func testNeverSynced() {
        XCTAssertEqual(SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: nil, now: now), .never)
        XCTAssertEqual(SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: 0, now: now), .never)
    }

    func testFreshAndStaleBoundary() {
        XCTAssertEqual(SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: now - 21_599, now: now),
                       .fresh(lastSync: now - 21_599))
        XCTAssertEqual(SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: now - 21_600, now: now),
                       .stale(lastSync: now - 21_600))
    }

    func testFutureTimestampIsFresh() {
        let s = SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: now + 600, now: now)
        XCTAssertEqual(s, .fresh(lastSync: now + 600))
        XCTAssertEqual(s.text(strapName: "Ahmed's strap", now: now), "Synced just now · Ahmed's strap")
    }

    func testTexts() {
        XCTAssertEqual(SyncPillState.syncing(chunks: 0).text(strapName: "WHOOP 4.0", now: now), "Syncing… · WHOOP 4.0")
        XCTAssertEqual(SyncPillState.syncing(chunks: 12).text(strapName: "WHOOP 4.0", now: now),
                       "Syncing… 12 chunks · WHOOP 4.0")
        XCTAssertEqual(SyncPillState.fresh(lastSync: now - 120).text(strapName: "X", now: now), "Synced 2 min ago · X")
        XCTAssertEqual(SyncPillState.stale(lastSync: now - 25_200).text(strapName: "X", now: now),
                       "Last synced 7 h ago · pull to sync")
        XCTAssertEqual(SyncPillState.never.text(strapName: "X", now: now), "Not synced yet · X")
    }

    /// A 5/MG with experimental history and no completed offload reads as live, like the Devices chip,
    /// never as "Not synced yet" forever. A real stamp still wins over the experimental flag.
    func testExperimentalLive() {
        XCTAssertEqual(SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: nil,
                                             experimental: true, now: now), .experimentalLive)
        XCTAssertEqual(SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: now - 60,
                                             experimental: true, now: now), .fresh(lastSync: now - 60))
    }

    /// "pull to sync" is only promised when a pull can actually reach the strap.
    func testStaleWhileDisconnected() {
        XCTAssertEqual(SyncPillState.stale(lastSync: now - 25_200).text(strapName: "X", now: now, connected: false),
                       "Last synced 7 h ago · strap not connected")
    }
}
