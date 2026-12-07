# Club 1964 "Gold Night" redesign (iOS)

Status: draft, awaiting the owner's approval. Date: 2026-12-07.

## Intent and why

Club 1964 is the owner's personal, sideloaded build of NOOP (offline WHOOP strap companion). The
owner wants it to look and feel like their own product, matching the Club 1964 brand (website:
navy night sky, peach and amber glow, white logo), and to make the strap's sync state obvious so the
data feels as "always up to date" as the WHOOP app.

The redesign is visual and structural only. The numbers the app computes, the BLE sync engine and the
stored data stay exactly as they are.

## Goals

1. **Gold Night look** across the iOS app: navy night-sky canvas (#0A0F3C to #000327) with a soft
   amber glow, rounded light liquid-glass cards, a dark theme with color in the data.
2. **San Francisco (SF Pro)** as the only typeface, replacing today's SF Rounded.
3. **Gold for titles only**: app name, screen titles, card headings and the selected tab. Numbers are
   white (#F4F1EA), labels soft blue-grey (#AEB5DA). Color lives in data: Charge green/teal, Effort
   orange, Rest/Sleep violet-blue, HRV teal, heart rate red.
4. **Icons everywhere**: every tab, every card heading, every list row.
5. **Tabs: Today, Sleep, Train, Coach, More** in a floating rounded glass tab bar.
6. **Names**: the user can set their own name (shown as "Good evening, <name>" on Today and on the
   "Connecting to your strap…" screen) and the strap's nickname is shown in the sync pill
   ("Synced 2 min ago · Ahmed's strap").
7. **Visible sync**: a sync pill on Today ("Synced X min ago"), pull-to-sync on Today and Sleep, and a
   warning when the last sync is stale.

## Non-goals

- No change to analytics formulas, decoders, stored values, migrations or BLE behavior. (AGENTS.md
  requires real-strap validation for those; they are out of scope.)
- No macOS or Android redesign. Shared files must still compile for macOS, and any shared token
  change will also show on macOS; that is acceptable.
- No new screens beyond what the tab change needs; deep screens (Settings, Devices, Labs, etc.) get
  the new look through tokens only, not new layouts.
- Not upstreaming to ryanbr/noop.

## Anti-goals (would be a failure even if it works)

- Gold used on numbers, body text or everywhere (the owner explicitly rejected this).
- Serif or rounded fonts; any web font bundled into the app.
- Hardcoded colors or fonts in views (design-system rule): every new color is a token.
- Text that becomes hard to read on glass (contrast must stay at least WCAG AA for body text).
- A sync indicator that claims something it cannot know (AGENTS.md "two readouts of one fact must not
  disagree"): the pill must use the same per-strap last-sync resolver the app already uses
  (`LastSyncAttribution`), never a second clock.
- Breaking the light-mode fallback so badly that a user who picks Light gets unreadable screens.

## Constraints

- SwiftUI, iOS 17+, XcodeGen (`project.yml`); never hand-edit `Strand.xcodeproj`.
- No Mac locally: everything is verified by GitHub Actions (`app-build.yml` compiles `NOOPiOS` and
  `Strand` and runs `StrandTests`; `swift-packages.yml` runs the `StrandDesign` tests). The IPA comes
  from `fork-testing-build.yml`.
- Design tokens only: `StrandPalette`, `StrandFont`, `NoopVisualStyle`, shared components.
  `StrandPalette`'s public API is frozen: change values and add tokens, do not rename or remove.
- `glassEffect` (iOS 26) is only available on the macos-26 runner SDK; the glass look must work on
  iOS 17 with `.ultraThinMaterial` plus tint, and may use `glassEffect` behind `#available(iOS 26, *)`.
- English for code comments and repo text.

## Approaches considered

1. **Tokens only.** Change palette, font and radii in `StrandDesign`; every screen picks it up.
   Cheapest and safest, but cannot deliver icons on tabs/cards, the tab change, the sync pill, the
   greeting name or the floating tab bar. Does not meet goals 4 to 7.
2. **Tokens plus a rebuilt shell and three key screens** (picked). Re-theme the tokens (so all ~30
   deep screens inherit Gold Night for free), then rebuild the parts the owner looks at daily: the tab
   bar, Today, Sleep and Coach, plus the sync pill and names. Meets every goal at moderate risk.
3. **Rewrite every screen.** Highest fidelity, but weeks of work, very high regression risk, and no
   Mac to check layouts on. Rejected.

The owner said "go ahead build it"; approach 2 was stated as the choice.

## Decided design

### Tokens (`Packages/StrandDesign`)

Dark values (light values get a sensible warm-light counterpart; dark is the default):

| Token | New dark value | Notes |
|---|---|---|
| `NoopVisualStyle.canvas` | #050A33 (solid fallback) | Screens draw the night-sky gradient #0A0F3C to #000327 behind content |
| `surface` | white 6.5% over canvas | glass card fill |
| `surfaceTop` | white 9% | raised glass |
| `border` | #B9C0E0 at 16% | card hairline |
| `primaryText` | #F4F1EA | numbers and body |
| `secondaryText` | #AEB5DA | labels |
| `tertiaryText` | #8E95BF | captions, unselected tab |
| new `titleGold` | gradient #FFE7A3 to #E8B84B to #C4922F; flat #E8B84B | titles only |
| new data colors | Charge #5EE3A1, Effort #FF8A4C, Rest #9D8CFF, HRV #3EE0B0, HR #FF6B6B, Sync #5EE3A1 | added as tokens; existing metric colors re-pointed where they already exist |
| `cardRadius` | 24 (from 22) | |
| `compactRadius` | 18 (from 16) | |

- New `AccentColor.gold` case becomes the default (`resolve` falls back to `.gold`). Mint and WHOOP
  Blue stay selectable. The accent drives controls (toggles, buttons), not text.
- New `ThemePreset.goldNight` becomes the default preset.
- `AppearanceMode` default becomes `.dark` for fresh installs.
- `NoopPanelSurface` on iOS: glass fill (`.ultraThinMaterial` tinted navy + `surface` overlay +
  `border` stroke + a 1pt top highlight), radius 24.
- `StrandFont`: `design: .rounded` becomes `.default` everywhere (SF Pro). Sizes and weights unchanged.
- New title style helper, e.g. `.strandTitleGold()`, used for screen titles and card headings.

### Shell (`StrandiOS/App/RootTabView.swift`)

- Tabs in order: **Today** (sun icon), **Sleep** (moon), **Train** (dumbbell, opens `WorkoutsView`),
  **Coach** (chat bubble, still hidden when Coach is disabled), **More** (grid of four squares).
- **Trends** moves to the top of the More list (it keeps its screen).
- Tab bar stays the **native `TabView`** (builder-check call): on iOS 26+ it already floats as a
  rounded glass capsule and shrinks on scroll; on iOS 17 to 25 it gets a translucent navy glass
  appearance. Selected tab gold (#E8B84B), unselected #8E95BF, SF Symbols on every tab. This keeps
  re-tap scroll-to-top, auto-hide, keyboard handling and accessibility for free. The mockup's exact
  60pt / 14pt geometry is dropped; the native bar is the closest safe match.

### Today

Matches the approved mockup (system-v3):

- Header: greeting "Good evening, <name>" (secondary text) above the gold "Club 1964" title; avatar
  button on the right (opens profile).
- Sync pill (glass capsule, green sync icon): "Synced 2 min ago · <strap nickname>". Uses
  `relativeAgo` and the existing per-strap last-sync value. While an offload runs it shows
  "Syncing…" (pulsing). If the last sync is older than 6 hours it turns amber: "Last synced 7 h ago,
  pull to sync". If the strap never synced: "Not synced yet".
- Hero card: Charge ring (score-colored, as today) with the white number and "Charge" label; gold state word
  ("Primed") and a one-line explanation.
- Three tiles: Effort, Sleep (hours), HRV, each with colored icon, white number, colored gradient bar.
- Rows: resting heart rate (red heart icon) and the existing Today cards beneath, re-skinned.
- Pull-to-sync triggers the same sync the app already triggers on refresh.
- Existing behaviors are kept: day swipe, the existing card set and order controls.

### Sleep

- Gold "Sleep" title, hero sleep ring with hours slept (white) and sleep performance.
- Stages hypnogram card (Awake / Light / Deep / REM in the existing stage colors), respiratory rate
  row, sleep debt row, each with icons.
- Pull-to-sync.

### Coach

- Gold "Coach" title, model pill (current model name), suggestion chips, user bubbles gold-tinted
  glass, assistant bubbles plain glass, input bar with mic and a gold send button.
- No change to the AI request logic (already fixed in this build).

### Names

- New profile key `profile.displayName` (string, optional, max 30 chars) edited in the profile
  screen ("Your name"). Empty means no name: the greeting is just "Good evening".
- The "Connecting to your strap…" screen says "Connecting to <name>'s strap…" when a name is set.
- Strap nickname: reuse `DeviceRegistry` rename (already exists). The sync pill shows the active
  strap's nickname, else brand+model ("WHOOP 4.0").
- `profile.displayName` stays local (not added to the `.noopbak` whitelist, so no Kotlin twin needed).

### Sync

The BLE engine is not touched. iOS already syncs in the background (bluetooth-central background
mode, state restoration, periodic offload). The redesign only makes the state visible (pill,
pull-to-sync, stale warning) using values the app already has.

## Calls made after the builder check

1. **Tab bar:** native, see Shell above.
2. **Saved settings:** Club 1964 has its own bundle ID (`com.club1964`), so on the owner's phone it is
   a fresh install with nothing saved; the new defaults apply without a migration. The Gold Night
   preset turns the day-cycle sky off (the navy gradient shows instead); a user who turns the sky or a
   custom background image back on still gets it.
3. **Charge ring color keeps following the score** (red / yellow / green), because the color carries
   meaning; the mockup was green only because 78 is a good score. No new chart style is needed: the
   default Titanium recovery ramp is already red to green (its "gold" was retired upstream on
   2026-06-22, and `StrandPalette.gold` now holds a blue), so gold stays on titles. The new title gold
   is a separate token (`titleGold`), not `StrandPalette.gold`.
4. **"Connecting to your strap…"** is not an existing string. The name goes where connection is
   already shown: the onboarding pairing pill ("Connecting to <name>'s strap…") and the connection
   label in the Today sync pill. No new screen.
5. **The sync pill replaces the header battery/sync button** on Today; battery level moves into the
   pill as a small icon and percent. The Data Sources "Strap history · Synced X ago" row stays (it is a
   detail view) but both read the same resolver and the same clock, so they cannot disagree.
6. **Today's third tile is "Sleep" showing hours slept** (violet), so a duration is never shown under
   a score label. The Sleep screen hero shows the Rest score.

## Left to the builder

- Exact light-mode values for the new tokens.
- Which existing Today cards keep their positions under the new hero and tiles.
- The precise SF Symbols per card and row (sun, moon.fill, dumbbell.fill, bubble.left.and.bubble.right.fill,
  square.grid.2x2.fill for tabs are the suggestion).
- How the night-sky gradient is drawn (one shared background view used by `ScreenScaffold` and
  `LiquidTodayView`).
- Splitting the work into reviewable commits.

## Verification

- `app-build.yml` green on both legs (iOS compile, macOS compile + `StrandTests`).
- `swift-packages.yml` green for `StrandDesign`.
- Unit tests for: sync pill state (fresh / syncing / stale / never), greeting with and without a
  name, default accent and appearance resolving to Gold Night on a fresh install.
- IPA built by `fork-testing-build.yml` and checked by the owner on their phone.
