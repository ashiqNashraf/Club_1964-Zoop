import XCTest
@testable import Strand

/// Pins the "Your name" sanitiser: blank means no name, surrounding whitespace is dropped, and long
/// input is capped at 30 characters so the Today greeting stays on one line.
final class ProfileDisplayNameTests: XCTestCase {
    func testSanitize() {
        XCTAssertNil(ProfileStore.sanitizeDisplayName(nil))
        XCTAssertNil(ProfileStore.sanitizeDisplayName("   "))
        XCTAssertEqual(ProfileStore.sanitizeDisplayName("  Ahmed \n"), "Ahmed")
        XCTAssertEqual(ProfileStore.sanitizeDisplayName("Ahmed Khan"), "Ahmed Khan")
        XCTAssertEqual(ProfileStore.sanitizeDisplayName(String(repeating: "a", count: 40))?.count, 30)
    }
}
