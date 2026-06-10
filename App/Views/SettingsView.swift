import SwiftUI
import MatrixCore

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKeys.llmModeEnabled, store: AppSettings.shared.defaults)
    private var llmModeEnabled = false
    @AppStorage(SettingsKeys.ollamaBaseURL, store: AppSettings.shared.defaults)
    private var baseURL = AppSettings.defaultBaseURL
    @AppStorage(SettingsKeys.ollamaModel, store: AppSettings.shared.defaults)
    private var model = ""

    @State private var availableModels: [String] = []
    @State private var testResult: String?
    @State private var isTesting = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("LLM 분류 사용", isOn: $llmModeEnabled)
                } header: {
                    Text("LLM 모드")
                } footer: {
                    Text("켜면 할 일 추가 시 Ollama LLM이 사분면 분류를 제안하고, Siri로 추가할 때 사분면을 말하지 않으면 자동 분류합니다.")
                }
                Section("Ollama 서버") {
                    TextField("서버 URL", text: $baseURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("모델명 (예: llama3.1)", text: $model)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button {
                        testConnection()
                    } label: {
                        if isTesting {
                            HStack {
                                ProgressView()
                                Text("연결 확인 중…")
                            }
                        } else {
                            Label("연결 테스트", systemImage: "antenna.radiowaves.left.and.right")
                        }
                    }
                    .disabled(isTesting)
                    if let testResult {
                        Text(testResult).font(.caption)
                    }
                    if !availableModels.isEmpty {
                        Picker("모델 선택", selection: $model) {
                            ForEach(availableModels, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                    }
                }
            }
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
    }

    private func testConnection() {
        testResult = nil
        isTesting = true
        Task {
            defer { isTesting = false }
            do {
                let models = try await OllamaClient(baseURL: baseURL, model: model, timeout: 10).listModels()
                availableModels = models
                testResult = "연결 성공 — 모델 \(models.count)개 발견"
                if model.isEmpty, let first = models.first {
                    model = first
                }
            } catch {
                availableModels = []
                testResult = "연결 실패: \(error.localizedDescription)"
            }
        }
    }
}
