import SwiftUI

/// The Club 1964 "Gold Night" canvas: a navy night sky (#0A0F3C → #000327) with a warm amber bloom low
/// on the leading side and a cool blue bloom high on the trailing side. Static (no animation), so it
/// costs one cached layer behind scrolling content. In the light scheme the tokens resolve to a pale
/// neutral wash, so the same call site stays correct when a user picks Light.
public struct NightSkyBackground: View {
    public init() {}

    public var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(colors: [StrandPalette.nightSkyTop, StrandPalette.nightSkyBottom],
                               startPoint: .top, endPoint: .bottom)
                Circle()
                    .fill(StrandPalette.nightGlowCool.opacity(0.35))
                    .frame(width: 220, height: 220)
                    .blur(radius: 60)
                    .position(x: geo.size.width + 20, y: geo.size.height * 0.18)
                Circle()
                    .fill(StrandPalette.nightGlow.opacity(0.30))
                    .frame(width: 300, height: 300)
                    .blur(radius: 70)
                    .position(x: -20, y: geo.size.height * 0.92)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
