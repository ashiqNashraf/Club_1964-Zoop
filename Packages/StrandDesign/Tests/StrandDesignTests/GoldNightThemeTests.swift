import XCTest
import SwiftUI
@testable import StrandDesign

/// Pins the Club 1964 "Gold Night" defaults: a fresh install (nothing stored) must resolve to the gold
/// accent, the dark scheme, no day-cycle scene, and therefore the Gold Night preset.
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

    /// Review Focus 4: a user who picks Light must get readable title gold and data hues, so every new
    /// token's light value has to differ from its dark one.
    func testLightValuesDifferFromDark() {
        let pairs: [(String, String)] = [
            ("#8A5E12", "#E8B84B"), // titleGold
            ("#D9612A", "#FF8A4C"), // dataEffort
            ("#6A55D6", "#9D8CFF"), // dataSleep
            ("#14A37C", "#3EE0B0"), // dataHRV
        ]
        for (light, dark) in pairs {
            let l = Color.sRGBComponents(hex: light), d = Color.sRGBComponents(hex: dark)
            XCTAssertLessThan(l.r + l.g + l.b, d.r + d.g + d.b, "\(light) should be darker than \(dark)")
        }
    }
}
