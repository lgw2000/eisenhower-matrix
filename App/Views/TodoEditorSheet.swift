import SwiftUI
import MatrixCore
import UserNotifications

struct TodoEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TodoStore.self) private var store

    let existing: TodoItem?
    @State private var title: String
    @State private var note: String
    @State private var quadrant: Quadrant
    @State private var hasDue: Bool
    @State private var dueDate: Date
    @State private var hasReminder: Bool
    @State private var reminderDate: Date
    @State private var tagsText: String
    @State private var suggestion: QuadrantSuggestion?
    @State private var isClassifying = false
    @State private var errorMessage: String?
    @State private var notificationsDenied = false

    private let settings = AppSettings.shared

    init(existing: TodoItem? = nil, initialQuadrant: Quadrant = .q2) {
        self.existing = existing
        _title = State(initialValue: existing?.title ?? "")
        _note = State(initialValue: existing?.note ?? "")
        _quadrant = State(initialValue: existing?.quadrant ?? initialQuadrant)
        _hasDue = State(initialValue: existing?.dueDate != nil)
        _dueDate = State(initialValue: existing?.dueDate ?? .now)
        _hasReminder = State(initialValue: existing?.reminderDate != nil)
        _reminderDate = State(initialValue: existing?.reminderDate ?? .now)
        _tagsText = State(initialValue: existing?.tags.joined(separator: ", ") ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("할 일") {
                    TextField("제목", text: $title)
                    TextField("메모", text: $note, axis: .vertical)
                }
                Section("사분면") {
                    quadrantGrid
                    if settings.llmModeEnabled {
                        aiSuggestionSection
                    }
                }
                Section("일정") {
                    Toggle("마감일", isOn: $hasDue.animation())
                    if hasDue {
                        DatePicker("마감", selection: $dueDate, displayedComponents: [.date])
                    }
                    Toggle("알림", isOn: $hasReminder.animation())
                    if hasReminder {
                        DatePicker("알림 시각", selection: $reminderDate)
                        if notificationsDenied {
                            // 스펙 §8: 권한 거부 시 안내만 하고 저장은 정상 진행
                            Text("알림 권한이 꺼져 있어요. 설정 > 알림에서 허용해 주세요.")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    }
                }
                Section("태그") {
                    TextField("쉼표로 구분 (예: 업무, 집안일)", text: $tagsText)
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(.red).font(.caption)
                    }
                }
            }
            .navigationTitle(existing == nil ? "할 일 추가" : "할 일 편집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") { saveTapped() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .task(id: hasReminder) {
                guard hasReminder else { return }
                let status = await UNUserNotificationCenter.current()
                    .notificationSettings().authorizationStatus
                notificationsDenied = (status == .denied)
            }
            .onChange(of: title) {
                suggestion = nil
            }
        }
    }

    private var quadrantGrid: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            GridRow {
                quadrantButton(.q1)
                quadrantButton(.q2)
            }
            GridRow {
                quadrantButton(.q3)
                quadrantButton(.q4)
            }
        }
    }

    private func quadrantButton(_ q: Quadrant) -> some View {
        Button {
            quadrant = q
        } label: {
            ZStack {
                if quadrant == q {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(LinearGradient(colors: [q.tint, q.tint.opacity(0.65)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .blur(radius: 3)
                        .padding(3)
                }
                VStack(spacing: 2) {
                    Text(q.name).font(.subheadline.bold())
                    Text(q.subtitle).font(.caption2)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .foregroundStyle(quadrant == q ? AnyShapeStyle(.white) : AnyShapeStyle(q.tint))
                .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 12))
            }
        }
        .buttonStyle(.plain)
    }

    private var aiSuggestionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                classify()
            } label: {
                if isClassifying {
                    HStack {
                        ProgressView()
                        Text("분류 중…")
                    }
                } else {
                    Label("AI 분류 추천", systemImage: "sparkles")
                }
            }
            .disabled(isClassifying || title.trimmingCharacters(in: .whitespaces).isEmpty)
            if let suggestion {
                InkGlassCard(tint: suggestion.quadrant.tint, cornerRadius: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("제안: \(suggestion.quadrant.name) (\(suggestion.quadrant.subtitle))")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        Text(suggestion.reason)
                            .font(.caption)
                            .foregroundStyle(.primary)
                        Button("이 사분면 적용") {
                            quadrant = suggestion.quadrant
                        }
                        .font(.caption.bold())
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func classify() {
        errorMessage = nil
        isClassifying = true
        Task {
            defer { isClassifying = false }
            do {
                suggestion = try await OllamaClient(settings: settings)
                    .classify(title: title, note: note, dueDate: hasDue ? dueDate : nil)
            } catch {
                errorMessage = "AI 분류 실패: \(error.localizedDescription)"
            }
        }
    }

    private func saveTapped() {
        let tags = tagsText.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        // 제안과 같은 사분면으로 저장할 때만 분류 이유를 기록한다.
        let reason = (suggestion?.quadrant == quadrant) ? suggestion?.reason : nil
        let due = hasDue ? dueDate : nil
        let reminder = hasReminder ? reminderDate : nil

        do {
            if let existing {
                let quadrantChanged = existing.quadrant != quadrant
                existing.title = title
                existing.note = note
                existing.quadrant = quadrant
                existing.dueDate = due
                existing.reminderDate = reminder
                existing.tags = tags
                if suggestion != nil {
                    existing.llmReason = reason          // 새 제안과 일치하면 기록, 불일치면 nil
                } else if quadrantChanged {
                    existing.llmReason = nil             // 제안 없이 사분면 변경 → 기존 이유 무효
                }
                // 제안도 없고 사분면도 그대로면 기존 이유 유지
                try store.save()
                syncNotification(for: existing)
            } else {
                let item = try store.add(title: title, quadrant: quadrant, note: note,
                                         dueDate: due, reminderDate: reminder,
                                         tags: tags, llmReason: reason)
                syncNotification(for: item)
            }
            dismiss()
        } catch {
            errorMessage = "저장 실패: \(error.localizedDescription)"
        }
    }

    private func syncNotification(for item: TodoItem) {
        NotificationScheduler.cancel(id: item.id)
        guard let reminder = item.reminderDate, !item.isDone else { return }
        let id = item.id
        let itemTitle = item.title
        let reason = item.llmReason
        Task {
            // 권한 요청이 끝난 뒤에 예약해야 최초 사용 시 첫 알림이 유실되지 않는다.
            await NotificationScheduler.requestAuthorizationIfNeeded()
            NotificationScheduler.schedule(id: id, title: itemTitle, date: reminder, reason: reason)
        }
    }
}
