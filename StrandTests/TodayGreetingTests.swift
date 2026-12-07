import XCTest
@testable import Strand

/// Review Focus 1: with no name set the greeting must read "Good evening" with no trailing comma.
final class TodayGreetingTests: XCTestCase {
    func testGreetingWithAndWithoutName() {
        XCTAssertEqual(TodayGreeting.text(hour: 8, name: "Ahmed"), "Good morning, Ahmed")
        XCTAssertEqual(TodayGreeting.text(hour: 14, name: nil), "Good afternoon")
        XCTAssertEqual(TodayGreeting.text(hour: 20, name: "  "), "Good evening")
    }

    func testBucketEdges() {
        XCTAssertEqual(TodayGreeting.text(hour: 11, name: nil), "Good morning")
        XCTAssertEqual(TodayGreeting.text(hour: 12, name: nil), "Good afternoon")
        XCTAssertEqual(TodayGreeting.text(hour: 17, name: nil), "Good evening")
    }
}
