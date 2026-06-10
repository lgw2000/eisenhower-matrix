import Foundation

public struct OllamaClient: Sendable {
    public let baseURL: String
    public let model: String
    public let timeout: TimeInterval
    let session: URLSession

    public init(baseURL: String, model: String, timeout: TimeInterval = 30, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.model = model
        self.timeout = timeout
        self.session = session
    }

    public init(settings: AppSettings, timeout: TimeInterval = 30) {
        self.init(baseURL: settings.ollamaBaseURL, model: settings.ollamaModel, timeout: timeout)
    }

    public func classify(title: String, note: String, dueDate: Date?, now: Date = .now) async throws -> QuadrantSuggestion {
        guard !model.trimmingCharacters(in: .whitespaces).isEmpty else { throw OllamaError.modelNotSet }
        let url = try endpoint("api/chat")

        let schema: [String: Any] = [
            "type": "object",
            "properties": [
                "quadrant": ["type": "integer", "enum": [1, 2, 3, 4]],
                "reason": ["type": "string"]
            ],
            "required": ["quadrant", "reason"]
        ]
        let body: [String: Any] = [
            "model": model,
            "stream": false,
            "format": schema,
            "messages": [
                ["role": "system", "content": ClassifierPrompt.system],
                ["role": "user", "content": ClassifierPrompt.user(title: title, note: note, dueDate: dueDate, now: now)]
            ]
        ]

        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data = try await send(request)

        struct ChatResponse: Decodable {
            struct Message: Decodable { let content: String }
            let message: Message
        }
        struct ClassificationDTO: Decodable {
            let quadrant: Int
            let reason: String
        }
        guard let chat = try? JSONDecoder().decode(ChatResponse.self, from: data),
              let dto = try? JSONDecoder().decode(ClassificationDTO.self, from: Data(chat.message.content.utf8)),
              let quadrant = Quadrant(rawValue: dto.quadrant) else {
            throw OllamaError.invalidResponse
        }
        return QuadrantSuggestion(quadrant: quadrant, reason: dto.reason)
    }

    /// 설정 화면 연결 테스트: 서버의 모델 이름 목록.
    public func listModels() async throws -> [String] {
        var request = URLRequest(url: try endpoint("api/tags"), timeoutInterval: timeout)
        request.httpMethod = "GET"
        let data = try await send(request)

        struct TagsResponse: Decodable {
            struct Model: Decodable { let name: String }
            let models: [Model]
        }
        guard let tags = try? JSONDecoder().decode(TagsResponse.self, from: data) else {
            throw OllamaError.invalidResponse
        }
        return tags.models.map(\.name)
    }

    private func endpoint(_ path: String) throws -> URL {
        let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme) else {
            throw OllamaError.invalidURL
        }
        url.append(path: path)
        return url
    }

    private func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw OllamaError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw OllamaError.serverError(http.statusCode) }
        return data
    }
}
