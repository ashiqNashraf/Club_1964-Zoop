import SwiftUI
import StrandDesign

/// What the Today sync pill says. Pure: every input is passed in (one clock, `now`), so the states and
/// the stale boundary are unit-tested without a strap (SyncPillStateTests).
///
/// It reads the SAME `LiveState` facts, in the same order, as the existing sync readouts
/// (`SyncChipState` on Devices, the Data Sources "Strap history" row): an offload in progress, then the
/// per-strap last-sync stamp, then a 5/MG whose history sync is experimental. So the pill cannot claim
/// something those readouts contradict.
enum SyncPillState: Equatable {
    case syncing(chunks: Int)
    case fresh(lastSync: TimeInterval)
    case stale(lastSync: TimeInterval)
    /// A 5/MG streaming live whose history offload is experimental and has not completed.
    case experimentalLive
    case never

    /// Older than this, the pill turns amber.
    static let staleAfter: TimeInterval = 6 * 3600

    static func resolve(backfilling: Bool, chunks: Int, lastSyncedAt: TimeInterval?,
                        experimental: Bool = false, now: TimeInterval) -> SyncPillState {
        if backfilling { return .syncing(chunks: chunks) }
        if let last = lastSyncedAt, last > 0 {
            // A future stamp (strap clock skew) reads as fresh; `relativeAgo` clamps it to "just now".
            return now - last >= staleAfter ? .stale(lastSync: last) : .fresh(lastSync: last)
        }
        return experimental ? .experimentalLive : .never
    }

    var isStale: Bool { if case .stale = self { return true } else { return false } }
    var isSyncing: Bool { if case .syncing = self { return true } else { return false } }

    /// `connected` only changes the stale hint: "pull to sync" is a promise only a connected strap can
    /// keep, so a disconnected one is told so instead.
    func text(strapName: String, now: TimeInterval, connected: Bool = true) -> String {
        switch self {
        case .syncing(let chunks):
            return chunks > 0
                ? String(localized: "Syncing… \(chunks) chunks · \(strapName)")
                : String(localized: "Syncing… · \(strapName)")
        case .fresh(let last):
            return String(localized: "Synced \(relativeAgo(last, now: now)) · \(strapName)")
        case .stale(let last):
            return connected
                ? String(localized: "Last synced \(relativeAgo(last, now: now)) · pull to sync")
                : String(localized: "Last synced \(relativeAgo(last, now: now)) · strap not connected")
        case .experimentalLive:
            return String(localized: "Live · history sync is experimental · \(strapName)")
        case .never:
            return String(localized: "Not synced yet · \(strapName)")
        }
    }
}

/// The Gold Night sync pill on Today: a glass capsule with a sync icon (green, amber when stale, pulsing
/// while an offload runs unless Reduce Motion is on), the state text with the active strap's nickname,
/// and the active device's own battery. Tapping opens Devices. Pull-to-sync stays on Today's scroll view.
///
/// Not drawn when the active device is neither the strap nor a ring with its own charge (#2208): every
/// line it could show would be a claim about a device nobody is wearing.
struct SyncPill: View {
    @EnvironmentObject private var live: LiveState
    @EnvironmentObject private var repo: Repository
    @EnvironmentObject private var router: NavRouter
    /// Active device's registry display name (nickname, else "Brand Model"). Re-read whenever the active
    /// device changes (`task(id:)`), because Devices opens as a sheet and Today never "reappears".
    @State private var strapName: String?
    /// The offload signal, debounced across the gap between chunks (same debounce the old header
    /// button used), so the text does not flicker Syncing → Synced → Syncing mid-offload.
    @State private var syncing = false

    private var batteryDisplay: LiquidTodayView.StrapBatteryDisplay {
        .resolve(activeIsWhoop: live.activeIsWhoop, connected: live.connected,
                 batteryPct: live.batteryPct, charging: live.charging,
                 ringPct: live.ouraBatteryPct, ringCharging: live.ouraWearState == .charging)
    }

    var body: some View {
        if case .notActiveDevice = batteryDisplay {
            EmptyView()
        } else {
            pill
                .debouncedSyncSignal(live.backfilling, into: $syncing)
                .task(id: repo.deviceId) { strapName = repo.activeDeviceDisplayName() }
        }
    }

    private var pill: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let now = context.date.timeIntervalSince1970
            let state = SyncPillState.resolve(backfilling: syncing,
                                              chunks: live.syncChunksThisSession,
                                              lastSyncedAt: live.lastSyncedAt,
                                              experimental: live.historySyncExperimental, now: now)
            let text = state.text(strapName: strapName ?? String(localized: "your strap"),
                                  now: now, connected: live.connected)
            Button { router.openDevices() } label: {
                HStack(spacing: 7) {
                    SyncPillIcon(syncing: state.isSyncing,
                                 tint: state.isStale ? StrandPalette.dataStale : StrandPalette.dataSync)
                    Text(text)
                        .font(StrandFont.footnote)
                        .foregroundStyle(StrandPalette.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    // Only the ACTIVE device's own charge (#2208): a disconnected strap's last reading is
                    // not a current charge, so it is not shown.
                    if case .charge(let pct, _, _) = batteryDisplay {
                        Image(systemName: batterySymbol(pct))
                            .font(StrandFont.caption)
                            .foregroundStyle(StrandPalette.textSecondary)
                            .accessibilityHidden(true)
                        Text("\(Int(pct.rounded()))%")
                            .font(StrandFont.captionNumber)
                            .foregroundStyle(StrandPalette.textSecondary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .noopPanel(cornerRadius: NoopVisualStyle.pillRadius)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(text))
            .accessibilityHint(Text("Opens Devices"))
        }
    }

    private func batterySymbol(_ pct: Double) -> String {
        switch pct {
        case ..<13: return "battery.0"
        case ..<38: return "battery.25"
        case ..<63: return "battery.50"
        case ..<88: return "battery.75"
        default:    return "battery.100"
        }
    }
}

/// The pill's sync glyph. The pulse lives in its own view that exists only while syncing, so it starts
/// every time an offload begins (a `repeatForever` started in the parent's `onAppear` would only run if
/// a sync was already active at appearance), and it is skipped under Reduce Motion.
private struct SyncPillIcon: View {
    let syncing: Bool
    let tint: Color

    var body: some View {
        if syncing {
            PulsingGlyph(tint: tint)
        } else {
            glyph(tint)
        }
    }

    fileprivate static func make(_ tint: Color) -> some View {
        Image(systemName: "arrow.triangle.2.circlepath")
            .font(StrandFont.caption.weight(.semibold))
            .foregroundStyle(tint)
            .accessibilityHidden(true)
    }

    private func glyph(_ tint: Color) -> some View { Self.make(tint) }

    /// Pulses only while the quiet-motion gate allows it: system Reduce Motion, Low Power Mode and the
    /// in-app "Reduce motion" toggle all pose it still (`NoopMotionState`, the gate every looping
    /// animation consults). If the gate closes mid-pulse the loop is replaced by the still glyph.
    private struct PulsingGlyph: View {
        let tint: Color
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ObservedObject private var motion = NoopMotionState.shared
        @State private var dim = false

        var body: some View {
            if motion.poseStill(reduceMotion) {
                SyncPillIcon.make(tint)
            } else {
                SyncPillIcon.make(tint)
                    .opacity(dim ? 0.35 : 1)
                    .onAppear {
                        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { dim = true }
                    }
            }
        }
    }
}
