import Foundation
import StrandAnalytics

struct AnthropicClient: AIProviderClient {

    /// Output cap for one reply. Current Claude models (Opus 5.5, Sonnet 5.5, Haiku 5.5) think before
    /// answering and that reasoning counts against `max_tokens`, so the old 4096 cap could be spent on
    /// thinking and return an empty or cut-off reply. A cap, not a target: the system prompt keeps
    /// replies short.
    static let maxTokens = 16_000

    /// Opening user turn used when the transcript starts with an assistant message (the proactive
    /// "Today's brief" is generated before the user has typed anything). The Messages API expects the
    /// conversation to open with a user turn, and this is the request that produced the brief.
    static let briefOpener = "Give me today's coaching brief."

    /// Shape the chat history for the Messages API: the conversation must open with a `user` turn, and
    /// consecutive turns from the same role are merged (a failed send can leave two user turns in a row).
    /// Empty turns are dropped. Pure, unit-testable.
    static func wireMessages(_ messages: [(role: ChatMessage.Role, content: String)]) -> [[String: Any]] {
        var out: [(role: String, content: String)] = []
        for m in messages {
            let text = m.content.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            let role = m.role.rawValue
            if out.isEmpty && role != ChatMessage.Role.user.rawValue {
                out.append((ChatMessage.Role.user.rawValue, briefOpener))
            }
            if let last = out.last, last.role == role {
                out[out.count - 1].content = last.content + "\n\n" + text
            } else {
                out.append((role, text))
            }
        }
        return out.map { ["role": $0.role, "content": $0.content] }
    }

    /// Pull the reply text out of a Messages API response. Current models can return `thinking` blocks
    /// before the answer, so every `text` block is joined instead of reading only the first block.
    /// Pure, unit-testable.
    static func replyText(_ json: [String: Any]) -> String {
        guard let content = json["content"] as? [[String: Any]] else { return "" }
        return content
            .filter { ($0["type"] as? String) == "text" }
            .compactMap { $0["text"] as? String }
            .joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func request(key: String, url: URL) -> URLRequest {
        var req = URLRequest(url: url)
        req.setValue(key, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        return req
    }

    func send(
        key: String,
        model: String,
        systemPrompt: String,
        messages: [(role: ChatMessage.Role, content: String)],
        session: URLSession
    ) async throws -> String {
        // Anthropic: system prompt is a top-level field, not a message role.
        let body: [String: Any] = [
            "model": model,
            "max_tokens": Self.maxTokens,
            "system": systemPrompt,
            "messages": Self.wireMessages(messages)
        ]

        var req = request(key: key, url: AIProvider.anthropic.endpoint)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let json = try await performRequest(req, session: session)
        let text = Self.replyText(json)
        guard !text.isEmpty else {
            if (json["stop_reason"] as? String) == "refusal" {
                throw AICoachError.emptyReply("Claude declined to answer that request. Try rephrasing the question.")
            }
            throw emptyReplyError(json)   // #1074: surface the provider's real error if the 200 body has one
        }
        return text
    }

    /// K1: Stream via `stream: true`. Anthropic SSE uses typed events; we extract `content_block_delta`
    /// with `text_delta` via `SseDeltas.anthropicDelta` (thinking deltas are skipped). Byte-parity pin in
    /// `SseDeltasTests.anthropicReassembleMatchesFullReply`.
    func stream(
        key: String,
        model: String,
        systemPrompt: String,
        messages: [(role: ChatMessage.Role, content: String)],
        session: URLSession,
        onDelta: (String) -> Void
    ) async throws {
        let body: [String: Any] = [
            "model": model,
            "max_tokens": Self.maxTokens,
            "system": systemPrompt,
            "messages": Self.wireMessages(messages),
            "stream": true
        ]

        var req = request(key: key, url: AIProvider.anthropic.endpoint)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        try await performStreamingRequest(req, session: session) { payload in
            if let delta = SseDeltas.anthropicDelta(payload) {
                onDelta(delta)
            }
        }
    }

    func fetchModels(key: String, session: URLSession) async throws -> [String] {
        var req = request(key: key, url: AIProvider.anthropic.modelsEndpoint)
        req.httpMethod = "GET"
        return parseModels(try await performRequest(req, session: session))
    }

    /// Pure: unwrap the `/models` body into ids (Anthropic keeps all non-empty). No network — unit-tested.
    func parseModels(_ json: [String: Any]) -> [String] {
        guard let list = json["data"] as? [[String: Any]] else { return [] }
        return list.compactMap { row in
            guard let id = row["id"] as? String, !id.isEmpty else { return nil }
            return id
        }
    }
}
