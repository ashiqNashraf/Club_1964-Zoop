import XCTest
@testable import Strand

/// Pins the Anthropic request/response shaping. Kotlin twin: `AnthropicWireTest`.
final class AnthropicClientWireTests: XCTestCase {

    func testReplyTextSkipsThinkingBlocks() {
        let body: [String: Any] = ["content": [
            ["type": "thinking", "thinking": ""],
            ["type": "text", "text": "Hello "],
            ["type": "text", "text": "there"]
        ]]
        XCTAssertEqual(AnthropicClient.replyText(body), "Hello there")
    }

    func testReplyTextEmptyWhenNoTextBlocks() {
        XCTAssertEqual(AnthropicClient.replyText(["content": [["type": "thinking", "thinking": ""]]]), "")
        XCTAssertEqual(AnthropicClient.replyText([:]), "")
    }

    func testWireMessagesOpensWithUserTurnAfterBrief() {
        let wire = AnthropicClient.wireMessages([(.assistant, "Today's brief"), (.user, "Why?")])
        XCTAssertEqual(wire.count, 3)
        XCTAssertEqual(wire[0]["role"] as? String, "user")
        XCTAssertEqual(wire[0]["content"] as? String, AnthropicClient.briefOpener)
        XCTAssertEqual(wire[1]["role"] as? String, "assistant")
        XCTAssertEqual(wire[2]["content"] as? String, "Why?")
    }

    func testWireMessagesMergesRepeatedRolesAndDropsEmpty() {
        let wire = AnthropicClient.wireMessages([(.user, "a"), (.user, "b"), (.assistant, "  "), (.assistant, "c")])
        XCTAssertEqual(wire.count, 2)
        XCTAssertEqual(wire[0]["content"] as? String, "a\n\nb")
        XCTAssertEqual(wire[1]["content"] as? String, "c")
    }

    func testRetiredModelsAreNotOffered() {
        XCTAssertTrue(AIProvider.retiredModels.isDisjoint(with: AIProvider.anthropic.modelOptions))
        XCTAssertFalse(AIProvider.retiredModels.contains(AIProvider.anthropic.defaultModel))
    }
}
