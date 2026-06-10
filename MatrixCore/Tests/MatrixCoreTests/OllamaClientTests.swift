import Foundation
import Testing
@testable import MatrixCore

@Suite("OllamaClient", .serialized)
struct OllamaClientTests {
    private func makeClient(model: String = "llama3.1") -> OllamaClient {
        OllamaClient(baseURL: "http://example.com:11434", model: model,
                     session: MockURLProtocol.makeSession())
    }

    private func chatBody(content: String) -> Data {
        try! JSONSerialization.data(withJSONObject: ["message": ["role": "assistant", "content": content]])
    }

    @Test func classifySuccess() async throws {
        MockURLProtocol.handler = { request in
            #expect(request.url?.path == "/api/chat")
            #expect(request.httpMethod == "POST")
            return (MockURLProtocol.response(for: request),
                    self.chatBody(content: #"{"quadrant": 1, "reason": "마감이 임박했습니다."}"#))
        }
        let suggestion = try await makeClient().classify(title: "보고서", note: "", dueDate: nil)
        #expect(suggestion == QuadrantSuggestion(quadrant: .q1, reason: "마감이 임박했습니다."))
    }

    @Test func classifyServerError() async {
        MockURLProtocol.handler = { request in
            (MockURLProtocol.response(for: request, status: 500), Data())
        }
        await #expect(throws: OllamaError.serverError(500)) {
            _ = try await makeClient().classify(title: "x", note: "", dueDate: nil)
        }
    }

    @Test func classifyMalformedContent() async {
        MockURLProtocol.handler = { request in
            (MockURLProtocol.response(for: request), self.chatBody(content: "JSON 아님"))
        }
        await #expect(throws: OllamaError.invalidResponse) {
            _ = try await makeClient().classify(title: "x", note: "", dueDate: nil)
        }
    }

    @Test func classifyOutOfRangeQuadrant() async {
        MockURLProtocol.handler = { request in
            (MockURLProtocol.response(for: request), self.chatBody(content: #"{"quadrant": 7, "reason": "?"}"#))
        }
        await #expect(throws: OllamaError.invalidResponse) {
            _ = try await makeClient().classify(title: "x", note: "", dueDate: nil)
        }
    }

    @Test func classifyWithoutModelThrows() async {
        await #expect(throws: OllamaError.modelNotSet) {
            _ = try await makeClient(model: "").classify(title: "x", note: "", dueDate: nil)
        }
    }

    @Test func classifyInvalidBaseURL() async {
        let client = OllamaClient(baseURL: "", model: "m", session: MockURLProtocol.makeSession())
        await #expect(throws: OllamaError.invalidURL) {
            _ = try await client.classify(title: "x", note: "", dueDate: nil)
        }
    }

    @Test func listModels() async throws {
        MockURLProtocol.handler = { request in
            #expect(request.url?.path == "/api/tags")
            let body = try JSONSerialization.data(withJSONObject:
                ["models": [["name": "llama3.1:latest"], ["name": "qwen3:8b"]]])
            return (MockURLProtocol.response(for: request), body)
        }
        let models = try await makeClient().listModels()
        #expect(models == ["llama3.1:latest", "qwen3:8b"])
    }
}
