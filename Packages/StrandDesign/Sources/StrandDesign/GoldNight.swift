import SwiftUI

// MARK: - Club 1964 "Gold Night" tokens
//
// Added tokens only (the existing StrandPalette API stays frozen). Rules the tokens encode:
//  - GOLD is for titles only: the app name, screen titles, card headings and the selected tab.
//    Numbers stay `textPrimary` (warm white), labels `textSecondary` (soft blue-grey).
//  - Colour lives in DATA: each metric family has one hue below. Charge keeps the score-driven
//    `recoveryColor(_:)` ramp, because there the colour itself carries meaning.
//  - The night sky (#0A0F3C → #000327 with an amber glow) is the canvas behind every iOS screen.
// Light values are darker twins so the same call sites stay readable on a white canvas.

public extension StrandPalette {

    // MARK: Title gold (titles only — never numbers or body text)
    // Light stops are dark enough for WCAG AA on the light canvas (#8A5E12 ≈ 5:1 on #F3F4F6).
    static let titleGold       = Color(light: "#8A5E12", dark: "#E8B84B")
    static let titleGoldTop    = Color(light: "#8F6214", dark: "#FFE7A3")
    static let titleGoldBottom = Color(light: "#6E4A0C", dark: "#C4922F")
    /// Top-to-bottom gold used as the foreground of titles (`strandTitleGold()`) and gold fills.
    static var titleGoldGradient: LinearGradient {
        LinearGradient(colors: [titleGoldTop, titleGold, titleGoldBottom], startPoint: .top, endPoint: .bottom)
    }
    /// Icons / text placed ON a gold fill (the Coach send button).
    static let onGold = Color(hex: "#1A1400")

    // MARK: Data hues (one per metric family)
    static let dataEffort = Color(light: "#D9612A", dark: "#FF8A4C")
    static let dataSleep  = Color(light: "#6A55D6", dark: "#9D8CFF")
    static let dataHRV    = Color(light: "#14A37C", dark: "#3EE0B0")
    static let dataHeart  = Color(light: "#D94C4C", dark: "#FF6B6B")
    static let dataSync   = Color(light: "#14A36B", dark: "#5EE3A1")
    static let dataStale  = Color(light: "#B87A10", dark: "#F5B54A")
    /// The lighter partner of each hue, for the two-stop gradient bars on Today's tiles.
    static let dataEffortHi = Color(light: "#E8823F", dark: "#FF5E3A")
    static let dataSleepHi  = Color(light: "#8A63D9", dark: "#B07BFF")
    static let dataHRVHi    = Color(light: "#1C8FD0", dark: "#2BB7FF")

    // MARK: Night sky
    static let nightSkyTop    = Color(light: "#F3F4F8", dark: "#0A0F3C")
    static let nightSkyBottom = Color(light: "#E7E9F2", dark: "#000327")
    /// Warm amber bloom (bottom-leading) and cool blue bloom (top-trailing) over the sky.
    static let nightGlow      = Color(light: "#FFD3A6", dark: "#FFB65C")
    static let nightGlowCool  = Color(light: "#C9D0F5", dark: "#3B4BD8")

    // MARK: Light glass (iOS card surface). 8-digit hex = RRGGBBAA.
    static let glassFill      = Color(light: "FFFFFFB3", dark: "FFFFFF11")
    static let glassTint      = Color(light: "FFFFFF00", dark: "0A0F3C59")
    static let glassBorder    = Color(light: "0000001A", dark: "B9C0E029")
    static let glassHighlight = Color(light: "FFFFFFCC", dark: "FFFFFF1F")
}

public extension View {
    /// Paints this view's text/shapes with the title gold gradient. Titles and card headings ONLY.
    func strandTitleGold() -> some View {
        foregroundStyle(StrandPalette.titleGoldGradient)
    }
}
