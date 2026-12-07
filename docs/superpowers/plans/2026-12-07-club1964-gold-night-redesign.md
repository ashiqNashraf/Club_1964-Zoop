# Club 1964 Gold Night Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the iOS app the approved Gold Night look (navy night sky, light glass cards, SF Pro, gold titles only, icons everywhere), the Today / Sleep / Train / Coach / More tabs, a sync pill, and the user's own name.

**Architecture:** Re-theme the shared tokens in `Packages/StrandDesign` so every screen inherits the look, then rework the iOS shell (`RootTabView`) and the three daily screens (Today = `LiquidTodayView`, Sleep, Coach). New logic (sync pill state, greeting, name sanitising) lives in small pure helpers with unit tests; views only render them.

**Tech Stack:** Swift 5.9+, SwiftUI (iOS 17+, macOS 13+), XcodeGen, XCTest. CI: GitHub Actions `app-build.yml`, `swift-packages.yml`, `fork-testing-build.yml`.

**Spec:** `docs/superpowers/specs/2026-12-07-club1964-gold-night-redesign-design.md`

## Global Constraints

- No local Swift toolchain: "run the test" steps run in CI (Task 9). Write tests first anyway; each task lists the tests that must pass there.
- Design tokens only in views: `StrandPalette`, `StrandFont`, `NoopVisualStyle`, shared components. No hex literals outside `Packages/StrandDesign`.
- `StrandPalette` public API is frozen: add tokens and change values, never rename or remove.
- Shared files (`Strand/**`, `Packages/**`) must still compile for macOS 13 (`Strand` scheme). Wrap iOS-only API in `#if os(iOS)`; `glassEffect` only behind `#available(iOS 26, *)`.
- No change to analytics, decoders, stored values, migrations or BLE code paths. Sync uses the existing `ble.syncNow()` and `LiveState` values only.
- Title gold: gradient `#FFE7A3 → #E8B84B → #C4922F`, flat `#E8B84B`. Numbers `#F4F1EA`, labels `#AEB5DA`, tertiary `#8E95BF`.
- Data colours: Effort `#FF8A4C`, Sleep `#9D8CFF`, HRV `#3EE0B0`, Heart `#FF6B6B`, Sync `#5EE3A1`, Stale `#F5B54A`. Charge keeps `StrandPalette.recoveryColor(score)`.
- Night sky: `#0A0F3C` (top) → `#000327` (bottom), amber glow `#FFB65C` at ~30% opacity, blurred, bottom-left.
- Radii: card 24, compact 18. Glass: white 6.5% fill, border `#B9C0E0` at 16%, 1pt top highlight white 12%.
- Gold is never used for numbers or body text.
- English for code comments. Do not commit or push unless the owner asks (Task 9 asks).
- Android is out of scope; new enum cases are iOS/macOS only (`AccentColor.gold`, `ThemePreset.goldNight`). Unknown raw values already resolve to a fallback on Android.

## Review Focus

1. **No name set** — greeting must read "Good evening" with no trailing comma; pairing pill "Connecting…". Test in Task 6.
2. **Strap never synced / two straps paired** — pill must say "Not synced yet", never a stale time from another strap; it reads `live.lastSyncedAt`, which is already per-strap (`LastSyncAttribution`). Test in Task 4.
3. **Strap timestamp in the future (clock skew)** — must read "Synced just now", not stale and not negative. Test in Task 4.
4. **Light mode chosen by the user** — every new token needs a readable light value. Test in Task 1 (light and dark components differ and are non-empty).
5. **Coach switched off** — tab bar shows four tabs; `.coach` deep link drops; `.trends` deep link still opens Trends inside More. Covered by Task 3's manual check list and the existing `coachEnabled` guard.

---

### Task 1: Gold Night tokens, glass surface and SF Pro

**Files:**
- Modify: `Packages/StrandDesign/Sources/StrandDesign/NoopVisualStyle.swift` (dark values, radii, `NoopPanelSurface`)
- Modify: `Packages/StrandDesign/Sources/StrandDesign/Palette.swift` (new tokens)
- Modify: `Packages/StrandDesign/Sources/StrandDesign/Typography.swift` (`.rounded` → `.default`)
- Modify: `Packages/StrandDesign/Sources/StrandDesign/Appearance.swift` (`AccentColor.gold`, `ThemePreset.goldNight`, defaults)
- Test: `Packages/StrandDesign/Tests/StrandDesignTests/GoldNightThemeTests.swift`

**Interfaces:**
- Produces:
  - `StrandPalette.titleGold: Color` (flat), `StrandPalette.titleGoldGradient: LinearGradient` (top→bottom)
  - `StrandPalette.dataEffort`, `.dataSleep`, `.dataHRV`, `.dataHeart`, `.dataSync`, `.dataStale: Color`
  - `StrandPalette.nightSkyTop`, `.nightSkyBottom`, `.nightGlow` (`#FFB65C`), `.nightGlowCool` (`#3B4BD8`): `Color`
  - `StrandPalette.onGold: Color` (`#1A1400`, icons/text placed on a gold fill)
  - `extension Text { func strandTitleGold() -> some View }` and `extension View { func strandTitleGold() -> some View }` (applies `titleGoldGradient` as foreground)
  - `AccentColor.gold` (label "Gold"), `AccentColor.defaultChoice == .gold`
  - `ThemePreset.goldNight` (label "Gold Night", recipe accent `.gold`, chart `.titanium`, backdrop `false`, cardOpacity `100`), listed FIRST in `allCases`
  - `AppearanceMode.defaultMode == .dark`
  - `SceneBackgroundPrefs.defaultEnabled == false`

- [ ] **Step 1: Write the failing tests** in `GoldNightThemeTests.swift`:

```swift
import XCTest
import SwiftUI
@testable import StrandDesign

final class GoldNightThemeTests: XCTestCase {
    func testDefaultsAreGoldNight() {
        XCTAssertEqual(AccentColor.defaultChoice, .gold)
        XCTAssertEqual(AccentColor.resolve("nonsense"), .gold)
        XCTAssertEqual(AppearanceMode.defaultMode, .dark)
        XCTAssertFalse(SceneBackgroundPrefs.defaultEnabled)
        XCTAssertEqual(ThemePreset.resolve("nonsense"), .goldNight)
        XCTAssertEqual(ThemePreset.selectable.first, .goldNight)
    }
    func testFreshInstallPrefsMatchGoldNightPreset() {
        XCTAssertEqual(ThemePreset.matching(accent: .gold, chart: .titanium,
                                            backdrop: false, cardOpacity: 100), .goldNight)
        // Existing presets still match their own recipes.
        XCTAssertEqual(ThemePreset.matching(accent: .mint, chart: .titanium,
                                            backdrop: true, cardOpacity: 100), .mint)
    }
    func testGoldIsSelectable() {
        XCTAssertTrue(AccentColor.allCases.contains(.gold))
        XCTAssertTrue(ThemePreset.selectable.contains(.mint)) // old presets stay available
    }
}
```

- [ ] **Step 2: Implement tokens and defaults.** Values from Global Constraints. Light-mode counterparts (builder's call, must stay AA-readable on white): title gold `#A8761C`, data colours darkened ~20%. `AccentColor.gold`: accent `Color(light: "#A8761C", dark: "#E8B84B")`, hover `#FFE7A3` dark, muted = accent at 0.18. `resolve` falls back to `.gold`. `ThemePreset.resolve` falls back to `.goldNight`. Keep `AppearanceMode.resolve` fallback as `.system` (an explicit stored value still wins); only add `defaultMode`.
- [ ] **Step 3: NoopVisualStyle dark values:** canvas `#050A33`, surface white @ 0.065, surfaceTop white @ 0.09, border `#B9C0E0` @ 0.16, primaryText `#F4F1EA`, secondaryText `#AEB5DA`, tertiaryText `#8E95BF`; `cardRadius = 24`, `compactRadius = 18`. Leave light values as they are.
- [ ] **Step 4: `NoopPanelSurface` iOS branch** becomes glass: `.ultraThinMaterial` tinted with `nightSkyTop` @ 0.35, then `surface` fill, `border` stroke 1pt, top highlight (white 0.12, 1pt, inner top edge). macOS branch unchanged.
- [ ] **Step 5: Typography:** every `design: .rounded` and `.withDesign(.rounded)` becomes `.default` (keep `StrandFont.rounded(_:)` as a name; its body returns the default design).
- [ ] **Step 6: Checkpoint.** Review `git diff Packages/StrandDesign` for hex literals outside token declarations. Tests run in Task 9.

---

### Task 2: Night sky background, gold screen titles, new defaults at call sites

**Files:**
- Create: `Packages/StrandDesign/Sources/StrandDesign/NightSkyBackground.swift`
- Modify: `Strand/Screens/ScreenScaffold.swift:76-82` (background) and `:117-132` (header)
- Modify: `Strand/Liquid/LiquidSky.swift:233-252` (`LiquidScaffoldSky` fallback)
- Modify defaults: `StrandiOS/App/StrandiOSApp.swift:41,45`, `Strand/App/StrandApp.swift:39,43`, `Strand/Screens/SettingsView.swift:130,139,143`, `Strand/MenuBar/MenuBarContent.swift:79`, `Strand/Liquid/LiquidSky.swift:233`, `Strand/Liquid/LiquidTodayView.swift:192`

**Interfaces:**
- Consumes: Task 1 tokens and defaults.
- Produces: `public struct NightSkyBackground: View` (no parameters; gradient + glow, `.ignoresSafeArea()`, `accessibilityHidden(true)`, `allowsHitTesting(false)`).

- [ ] **Step 1:** Write `NightSkyBackground`: vertical `LinearGradient(nightSkyTop → nightSkyBottom)` plus a `Circle().fill(nightGlow.opacity(0.30)).blur(radius: 60)` sized 260, offset to bottom-leading, and a second softer blue glow top-trailing (`nightGlowCool` @ 0.35) as in the mockup. In light scheme it renders `NoopVisualStyle.canvas` only.
- [ ] **Step 2:** `ScreenScaffold` iOS: replace `StrandPalette.surfaceBase` in the background `ZStack` with `NightSkyBackground()`; macOS keeps `surfaceBase`. Header title: `.font(StrandFont.title1).fontWeight(.bold).strandTitleGold()`.
- [ ] **Step 3:** `LiquidScaffoldSky`: when there is no custom image and the day-cycle sky is off, draw `NightSkyBackground()` (iOS) instead of nothing.
- [ ] **Step 4:** Point every listed `@AppStorage` default at `AppearanceMode.defaultMode.rawValue`, `AccentColor.defaultChoice.rawValue`, `SceneBackgroundPrefs.defaultEnabled`. No other behaviour change.
- [ ] **Step 5: Checkpoint.** `grep -rn "AppearanceMode.system.rawValue\|AccentColor.mint.rawValue\|showDayCycleBackground = true" Strand StrandiOS` returns nothing.

---

### Task 3: Tab shell — Today, Sleep, Train, Coach, More

**Files:**
- Modify: `StrandiOS/App/RootTabView.swift` (lines ~129-141 tabs, ~228-231 `.trends` route, ~461-537 More list, ~600-630 `MoreDestination`)

**Interfaces:**
- Consumes: `StrandPalette.titleGold`, `StrandPalette.textTertiary`.
- Produces: tags `0 Today, 1 Sleep, 2 Train, 3 Coach, 4 More`; `MoreDestination.trends`.

- [ ] **Step 1:** Tabs: `tab(todayTabRoot, "Today", "sun.max.fill", …).tag(0)`, `tab(SleepView(), "Sleep", "moon.fill", …).tag(1)`, `tab(WorkoutsView(), "Train", "dumbbell.fill", …).tag(2)`, Coach `"bubble.left.and.bubble.right.fill"` `.tag(3)` (keep its `coachEnabled` guard), More `"square.grid.2x2.fill"` `.tag(4)`. Keep `tabPaths` / `scrollTop` indices aligned with the tags.
- [ ] **Step 2:** `.tint(StrandPalette.titleGold)` on the `TabView`. iOS 17-25 only (`if #unavailable(iOS 26)`): configure `UITabBarAppearance` once in `init` with a translucent background (`.systemUltraThinMaterialDark`, navy tint from `nightSkyTop` @ 0.6) and unselected item colour `textTertiary`. iOS 26+: native glass bar unchanged.
- [ ] **Step 3:** Add `MoreDestination.trends` → `TrendsView()` and a first row `MoreRow("Trends", "chart.line.uptrend.xyaxis", .trends)` at the top of the "Insights" section. Remove the "Workouts" row from "Body" (it is now a tab).
- [ ] **Step 4:** `.trends` deep link: set `selectedTab = 4` and `tabPaths[4] = NavigationPath([MoreDestination.trends])`. Update the stale comment ("Trends is a primary tab on iPhone").
- [ ] **Step 5: Checkpoint (manual list for the on-phone check in Task 9):** five tabs with icons; re-tap scrolls to top; Coach off → four tabs; Today widget "Trends" link lands in More › Trends.

---

### Task 4: Sync pill state (pure) and view

**Files:**
- Create: `Strand/Screens/SyncPill.swift`
- Test: `StrandTests/SyncPillStateTests.swift`

**Interfaces:**
- Consumes: `relativeAgo(_:now:)` (ScreenScaffold.swift), `LiveState.backfilling`, `.syncChunksThisSession`, `.lastSyncedAt`, `.batteryPct`, `DeviceRegistry.devices` / `.activeDeviceId`, `PairedDevice.displayName`.
- Produces:

```swift
enum SyncPillState: Equatable {
    case syncing(chunks: Int)
    case fresh(lastSync: TimeInterval)
    case stale(lastSync: TimeInterval)
    case never
    static let staleAfter: TimeInterval = 6 * 3600
    static func resolve(backfilling: Bool, chunks: Int,
                        lastSyncedAt: TimeInterval?, now: TimeInterval) -> SyncPillState
    func text(strapName: String, now: TimeInterval) -> String
}
struct SyncPill: View   // reads LiveState + DeviceRegistry from the environment
```

- [ ] **Step 1: Write the failing tests:**

```swift
@testable import Strand
import XCTest
final class SyncPillStateTests: XCTestCase {
    let now: TimeInterval = 1_800_000_000
    func testSyncingWins() {
        XCTAssertEqual(SyncPillState.resolve(backfilling: true, chunks: 3, lastSyncedAt: now - 99_999, now: now), .syncing(chunks: 3))
    }
    func testNeverSynced() {
        XCTAssertEqual(SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: nil, now: now), .never)
        XCTAssertEqual(SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: 0, now: now), .never)
    }
    func testFreshAndStaleBoundary() {
        XCTAssertEqual(SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: now - 21_599, now: now), .fresh(lastSync: now - 21_599))
        XCTAssertEqual(SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: now - 21_600, now: now), .stale(lastSync: now - 21_600))
    }
    func testFutureTimestampIsFresh() {
        let s = SyncPillState.resolve(backfilling: false, chunks: 0, lastSyncedAt: now + 600, now: now)
        XCTAssertEqual(s, .fresh(lastSync: now + 600))
        XCTAssertEqual(s.text(strapName: "Ahmed's strap", now: now), "Synced just now · Ahmed's strap")
    }
    func testTexts() {
        XCTAssertEqual(SyncPillState.syncing(chunks: 0).text(strapName: "WHOOP 4.0", now: now), "Syncing… · WHOOP 4.0")
        XCTAssertEqual(SyncPillState.syncing(chunks: 12).text(strapName: "WHOOP 4.0", now: now), "Syncing… 12 chunks · WHOOP 4.0")
        XCTAssertEqual(SyncPillState.fresh(lastSync: now - 120).text(strapName: "X", now: now), "Synced 2 min ago · X")
        XCTAssertEqual(SyncPillState.stale(lastSync: now - 25_200).text(strapName: "X", now: now), "Last synced 7 h ago · pull to sync")
        XCTAssertEqual(SyncPillState.never.text(strapName: "X", now: now), "Not synced yet · X")
    }
}
```

- [ ] **Step 2: Implement `SyncPillState`** in `SyncPill.swift`; strings via `String(localized:)`; times via `relativeAgo`.
- [ ] **Step 3: Implement `SyncPill` view:** glass capsule (`.noopPanel(cornerRadius: 999)`), leading `arrow.triangle.2.circlepath` icon tinted `dataSync` (`dataStale` when stale; pulsing opacity while syncing), text `footnote` in `textPrimary`, trailing battery glyph + percent from `live.batteryPct` when present. Strap name = active `PairedDevice.displayName`, fallback "your strap". Time from a `TimelineView(.periodic(from: .now, by: 60))` so the label ages without a new sync. Tap → `router.openDevices()`. Accessibility label = the full text.

---

### Task 5: Today — header, sync pill, hero and tiles

**Files:**
- Modify: `Strand/Liquid/LiquidTodayView.swift` — `// MARK: - Scene` (~565-738), `// MARK: - Synthesis` (~1151-1246), `// MARK: - Key metrics grid` (~1313), `LiquidBatteryButton` (~2900-2960), `greeting` (~1981)
- Create: `Strand/Liquid/TodayGreeting.swift`
- Test: `StrandTests/TodayGreetingTests.swift`

**Interfaces:**
- Consumes: `SyncPill` (Task 4), `ProfileStore.displayName` (Task 6 — if Task 6 is not done yet, pass `nil`), Task 1 tokens.
- Produces: `enum TodayGreeting { static func text(hour: Int, name: String?) -> String }`

- [ ] **Step 1: Write the failing tests:**

```swift
func testGreetingWithAndWithoutName() {
    XCTAssertEqual(TodayGreeting.text(hour: 8, name: "Ahmed"), "Good morning, Ahmed")
    XCTAssertEqual(TodayGreeting.text(hour: 14, name: nil), "Good afternoon")
    XCTAssertEqual(TodayGreeting.text(hour: 20, name: "  "), "Good evening")
}
```

(Hour buckets copy the existing `greeting` property at `LiquidTodayView.swift:1981`. A blank or whitespace name counts as no name.)

- [ ] **Step 2: Implement `TodayGreeting`** and make the existing `greeting` property call it.
- [ ] **Step 3: Header (Scene section), only on the current day:** greeting (`subhead`, `textSecondary`) above "Club 1964" (`title1`, bold, `.strandTitleGold()`); `dayTitle` + `dateLine` move to one caption line under it, still tappable for the day picker. On past days keep the day title as the heading (gold). Trailing: the existing avatar button (`ProfileAvatarView`).
- [ ] **Step 4:** Replace `LiquidBatteryButton` in the header cluster with `SyncPill()` placed on its own row under the header. Keep `LiquidSyncStatusRow` in Data Sources (same `LiveState` values, so they agree). Pull-to-sync (`// MARK: - Liquid pull-to-refresh`) unchanged.
- [ ] **Step 5: Hero:** ring stays `recoveryColor(score)`; number `textPrimary` bold; state word (`StrandPalette.recoveryState`, title-cased) uses `.strandTitleGold()`; one-line explanation `textSecondary`.
- [ ] **Step 6: Tiles row (three glass tiles):** Effort (`flame.fill`, `dataEffort`, today's effort, bar fraction `effort/100`), Sleep (`moon.fill`, `dataSleep`, hours slept "7h 42", bar = hours/8 capped at 1), HRV (`waveform.path.ecg`, `dataHRV`, ms, bar = hrv/baseline capped at 1). Numbers `textPrimary`; labels overline `textSecondary`; bars are `LinearGradient` from the token to its lighter partner. Missing value → "—" and an empty bar. Reuse the values the Key metrics grid already reads; do not add new data reads.
- [ ] **Step 7:** Every remaining Today card heading gets an SF Symbol and `.strandTitleGold()` heading (card headings only; values stay white).

---

### Task 6: Your name — profile field, greeting, pairing pill

**Files:**
- Modify: `Strand/Data/Profile.swift` (new key + property + sanitiser)
- Modify: `Strand/Screens/SettingsView.swift` (Profile section: "Your name" `TextField` above date of birth)
- Modify: `Strand/Onboarding/OnboardingWizard.swift:602` (pairing pill)
- Test: `StrandTests/ProfileDisplayNameTests.swift`

**Interfaces:**
- Produces: `ProfileStore.displayName: String?` (`@Published`, key `"profile.displayName"`, NOT added to the `.noopbak` whitelist); `static func sanitizeDisplayName(_ raw: String?) -> String?`.

- [ ] **Step 1: Write the failing tests:**

```swift
func testSanitize() {
    XCTAssertNil(ProfileStore.sanitizeDisplayName(nil))
    XCTAssertNil(ProfileStore.sanitizeDisplayName("   "))
    XCTAssertEqual(ProfileStore.sanitizeDisplayName("  Ahmed \n"), "Ahmed")
    XCTAssertEqual(ProfileStore.sanitizeDisplayName(String(repeating: "a", count: 40))?.count, 30)
}
```

- [ ] **Step 2: Implement** the property (didSet stores the sanitised value or removes the key) and the sanitiser (trim whitespace/newlines, cap 30 characters, empty → nil).
- [ ] **Step 3: Settings field:** `TextField("Your name", text:)` with `person.fill` icon; binding writes through the sanitiser.
- [ ] **Step 4: Pairing pill:** `"Connecting to \(name)'s strap…"` when a name is set, else `"Connecting…"`.
- [ ] **Step 5:** Wire `profile.displayName` into `TodayGreeting.text` in `LiquidTodayView` (Task 5 Step 2).

---

### Task 7: Sleep screen

**Files:**
- Modify: `Strand/Screens/SleepView.swift` — scaffold (~157-164), `0. REST HERO` (~343), `1. HERO — stage breakdown` (~650), `2. Metric grid` (~1702)

**Interfaces:**
- Consumes: Task 1 tokens, `ScreenScaffold` gold title (Task 2), `ble.syncNow()` via `@EnvironmentObject var ble: BLEManager` (same object `LiquidTodayView` uses).

- [ ] **Step 1:** `onRefresh`: call `ble.syncNow()` (it gates itself on connected + bonded + not already syncing) then `await repo.refresh()`.
- [ ] **Step 2:** Rest hero: number `textPrimary` bold, "Rest" label overline, gauge keeps its data colour; hero heading gold.
- [ ] **Step 3:** Stage breakdown card: heading "Stages" with `chart.bar.xaxis` icon, gold heading; stage colours unchanged.
- [ ] **Step 4:** Metric grid tiles: each gets its SF Symbol (respiratory rate `lungs.fill`, sleep debt `hourglass`, efficiency `gauge.with.dots.needle.50percent`, latency `timer`); numbers white.

---

### Task 8: Coach screen

**Files:**
- Modify: `Strand/Screens/CoachView.swift` — `// MARK: - Connected state` (~394-807) and the K4 input bar (~808)

**Interfaces:**
- Consumes: Task 1 tokens. No change to `AICoach` logic.

- [ ] **Step 1:** Model pill under the title: glass capsule, `cpu` icon, current model id in `footnote`.
- [ ] **Step 2:** User bubble: glass with `titleGold` @ 0.14 tint and `titleGold` @ 0.35 border; assistant bubble: plain glass; text `textPrimary`.
- [ ] **Step 3:** Suggestion chips: glass capsules with leading SF Symbol each.
- [ ] **Step 4:** Input bar: glass capsule, mic button (existing K4 voice input), send button = gold circle (`titleGoldGradient` fill, `arrow.up` in `onGold`).

---

### Task 9: Verify in CI and on the phone

**Files:** none new (`docs/` spec already updated).

- [ ] **Step 1:** Ask the owner for permission to commit, and for the GitHub fork to push to (origin is upstream `ryanbr/noop`; do not push there).
- [ ] **Step 2:** On approval: branch `club1964/gold-night`, one commit per task (message ends with the co-author line), push to the owner's fork.
- [ ] **Step 3:** Dispatch `app-build.yml` and `swift-packages.yml`. Expected: both legs green; `GoldNightThemeTests`, `SyncPillStateTests`, `TodayGreetingTests`, `ProfileDisplayNameTests`, `AnthropicClientWireTests` pass.
- [ ] **Step 4:** Fix any compile error from the logs, re-run until green.
- [ ] **Step 5:** Dispatch `fork-testing-build.yml`; download `NOOP-ios-unsigned-*.ipa`; owner sideloads and walks the Task 3 manual list plus: Gold Night look, name greeting, pill states.
