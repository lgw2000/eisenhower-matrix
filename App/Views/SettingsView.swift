import SwiftUI
import UniformTypeIdentifiers
import MatrixCore

/// JSON 백업 파일 문서 (내보내기/가져오기용).
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TodoStore.self) private var store
    @AppStorage(SettingsKeys.llmModeEnabled, store: AppSettings.shared.defaults)
    private var llmModeEnabled = false
    @AppStorage(SettingsKeys.ollamaBaseURL, store: AppSettings.shared.defaults)
    private var baseURL = AppSettings.defaultBaseURL
    @AppStorage(SettingsKeys.ollamaModel, store: AppSettings.shared.defaults)
    private var model = ""
    @AppStorage(SettingsKeys.morningSummaryEnabled, store: AppSettings.shared.defaults)
    private var morningSummaryEnabled = false
    @AppStorage(SettingsKeys.morningSummaryHour, store: AppSettings.shared.defaults)
    private var morningSummaryHour = 8
    @AppStorage(SettingsKeys.weeklyReviewEnabled, store: AppSettings.shared.defaults)
    private var weeklyReviewEnabled = false
    @AppStorage(SettingsKeys.autoPromoteEnabled, store: AppSettings.shared.defaults)
    private var autoPromoteEnabled = true
    @AppStorage(SettingsKeys.autoArchiveEnabled, store: AppSettings.shared.defaults)
    private var autoArchiveEnabled = false

    @State private var availableModels: [String] = []
    @State private var testResult: String?
    @State private var isTesting = false
    @State private var exportDoc: BackupDocument?
    @State private var showingExport = false
    @State private var showingImport = false
    @State private var backupMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("아침 요약 알림", isOn: $morningSummaryEnabled)
                    if morningSummaryEnabled {
                        Picker("시각", selection: $morningSummaryHour) {
                            ForEach(6...11, id: \.self) { h in
                                Text("오전 \(h)시").tag(h)
                            }
                        }
                    }
                    Toggle("주간 리뷰 알림", isOn: $weeklyReviewEnabled)
                } header: {
                    Text("알림")
                } footer: {
                    Text("아침 요약은 그날의 현황(즉시 실행·지난 일·인박스)을, 주간 리뷰는 매주 일요일 아침 정리 시간을 알려줍니다.")
                }
                Section {
                    Toggle("마감 임박 자동 승격", isOn: $autoPromoteEnabled)
                    Toggle("오래된 ‘제거’ 자동 보관", isOn: $autoArchiveEnabled)
                } header: {
                    Text("자동화")
                } footer: {
                    Text("‘계획’ 항목의 마감이 다가오면 ‘즉시 실행’으로 옮깁니다. 자동 보관은 ‘제거’ 칸에서 \(Tuning.staleQ4Days)일 넘은 항목을 완료 보관함으로 정리합니다(되살릴 수 있어요).")
                }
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
                Section {
                    Button {
                        if let data = try? store.exportData() {
                            exportDoc = BackupDocument(data: data)
                            showingExport = true
                        }
                    } label: {
                        Label("백업 내보내기", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showingImport = true
                    } label: {
                        Label("백업 가져오기", systemImage: "square.and.arrow.down")
                    }
                    if let backupMessage {
                        Text(backupMessage).font(.caption).foregroundStyle(.secondary)
                    }
                } header: {
                    Text("데이터")
                } footer: {
                    Text("모든 할 일을 JSON 파일로 내보내거나 복원합니다. 가져오기는 같은 항목은 건너뛰고 새 항목만 추가합니다.")
                }
            }
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
            .fileExporter(isPresented: $showingExport,
                          document: exportDoc ?? BackupDocument(data: Data()),
                          contentType: .json,
                          defaultFilename: "DMatrix-backup") { _ in }
            .fileImporter(isPresented: $showingImport,
                          allowedContentTypes: [.json]) { result in
                handleImport(result)
            }
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            guard let data = try? Data(contentsOf: url),
                  let n = try? store.importData(data, replace: false) else {
                backupMessage = "가져오기 실패"
                return
            }
            backupMessage = "\(n)개 항목을 가져왔어요"
        case .failure:
            backupMessage = "가져오기 취소됨"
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
