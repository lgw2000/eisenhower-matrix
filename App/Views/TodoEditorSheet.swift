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
    @State private var recurrence: Recurrence
    @State private var recurrenceInterval: Int
    @State private var hasRecurrenceEnd: Bool
    @State private var recurrenceEndDate: Date
    @State private var subtasks: [Subtask]
    @State private var newSubtask = ""
    @State private var delegatee: String
    @State private var hasFollowUp: Bool
    @State private var followUpDate: Date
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
        _recurrence = State(initialValue: existing?.recurrence ?? .none)
        _recurrenceInterval = State(initialValue: max(1, existing?.recurrenceInterval ?? 1))
        _hasRecurrenceEnd = State(initialValue: existing?.recurrenceEndDate != nil)
        _recurrenceEndDate = State(initialValue: existing?.recurrenceEndDate
                                   ?? Calendar.current.date(byAdding: .month, value: 3, to: .now) ?? .now)
        _subtasks = State(initialValue: existing?.subtasks ?? [])
        _delegatee = State(initialValue: existing?.delegatee ?? "")
        _hasFollowUp = State(initialValue: existing?.followUpDate != nil)
        _followUpDate = State(initialValue: existing?.followUpDate
                              ?? Calendar.current.date(byAdding: .day, value: 3, to: .now) ?? .now)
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
                if quadrant == .q3 {
                    Section {
                        TextField("위임 대상 (누구에게)", text: $delegatee)
                        Toggle("팔로업 알림", isOn: $hasFollowUp.animation())
                        if hasFollowUp {
                            DatePicker("확인 시각", selection: $followUpDate)
                        }
                    } header: {
                        Text("위임")
                    } footer: {
                        Text("‘위임’은 긴급하지만 내가 안 해도 되는 일. 누구에게 맡겼는지와 확인할 시점을 적어두세요.")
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
                    if hasDue {
                        reminderLeadChips
                    }
                }
                Section("반복") {
                    Picker("반복", selection: $recurrence.animation()) {
                        ForEach(Recurrence.allCases, id: \.self) { r in
                            Text(r.label).tag(r)
                        }
                    }
                    if recurrence != .none {
                        Stepper(value: $recurrenceInterval, in: 1...30) {
                            Text("간격: \(recurrenceInterval)\(recurrence.unitWord)마다")
                        }
                        Toggle("반복 종료일", isOn: $hasRecurrenceEnd.animation())
                        if hasRecurrenceEnd {
                            DatePicker("종료", selection: $recurrenceEndDate, displayedComponents: [.date])
                        }
                    }
                }
                Section("하위 작업") {
                    ForEach($subtasks) { $sub in
                        HStack {
                            Button {
                                $sub.isDone.wrappedValue.toggle()
                            } label: {
                                Image(systemName: sub.isDone ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(quadrant.tint)
                            }
                            .buttonStyle(.borderless)
                            TextField("하위 작업", text: $sub.title)
                                .strikethrough(sub.isDone)
                        }
                    }
                    .onDelete { subtasks.remove(atOffsets: $0) }
                    HStack {
                        Image(systemName: "plus.circle")
                            .foregroundStyle(.secondary)
                        TextField("하위 작업 추가", text: $newSubtask)
                            .onSubmit(addSubtask)
                        if !newSubtask.trimmingCharacters(in: .whitespaces).isEmpty {
                            Button("추가", action: addSubtask)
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
        let selected = quadrant == q
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Button {
            quadrant = q
        } label: {
            VStack(spacing: 2) {
                Text(q.name).font(.subheadline.bold())
                Text(q.subtitle).font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .foregroundStyle(selected ? Color.white : q.tint)
            .background(shape.fill(selected ? q.tint : q.tint.opacity(0.10)))
            .overlay(shape.strokeBorder(q.tint.opacity(selected ? 0 : 0.35), lineWidth: 1))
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
                ClaudeCard(tint: suggestion.quadrant.tint, cornerRadius: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("제안: \(suggestion.quadrant.name) (\(suggestion.quadrant.subtitle))")
                            .font(.subheadline.bold())
                            .foregroundStyle(suggestion.quadrant.tint)
                        Text(suggestion.reason)
                            .font(.caption)
                            .foregroundStyle(.primary)
                        Button("이 사분면 적용") {
                            quadrant = suggestion.quadrant
                        }
                        .font(.caption.bold())
                    }
                    .padding(12)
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

    /// 마감일 기준 빠른 알림 설정 칩.
    private var reminderLeadChips: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("마감 기준 알림")
                .font(.caption2)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                leadChip("당일 9시", daysBefore: 0)
                leadChip("1일 전", daysBefore: 1)
                leadChip("3일 전", daysBefore: 3)
            }
        }
    }

    private func leadChip(_ label: String, daysBefore: Int) -> some View {
        Button(label) { setReminderRelativeToDue(daysBefore: daysBefore) }
            .font(.caption)
            .buttonStyle(.bordered)
            .tint(quadrant.tint)
    }

    private func setReminderRelativeToDue(daysBefore: Int) {
        let cal = Calendar.current
        let base = cal.date(byAdding: .day, value: -daysBefore, to: dueDate) ?? dueDate
        let at9 = cal.date(bySettingHour: 9, minute: 0, second: 0, of: base) ?? base
        withAnimation {
            hasReminder = true
            reminderDate = at9
        }
    }

    private func addSubtask() {
        let t = newSubtask.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        subtasks.append(Subtask(title: t))
        newSubtask = ""
    }

    private func saveTapped() {
        let tags = tagsText.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        // 제안과 같은 사분면으로 저장할 때만 분류 이유를 기록한다.
        let reason = (suggestion?.quadrant == quadrant) ? suggestion?.reason : nil
        let due = hasDue ? dueDate : nil
        let reminder = hasReminder ? reminderDate : nil
        let delegateeValue = quadrant == .q3 ? delegatee.trimmingCharacters(in: .whitespaces) : ""
        let followUp = (quadrant == .q3 && hasFollowUp) ? followUpDate : nil

        do {
            if let existing {
                let quadrantChanged = existing.quadrant != quadrant
                existing.title = title
                existing.note = note
                existing.quadrant = quadrant
                existing.dueDate = due
                existing.reminderDate = reminder
                existing.tags = tags
                existing.recurrence = recurrence
                existing.recurrenceInterval = recurrenceInterval
                existing.recurrenceEndDate = (recurrence != .none && hasRecurrenceEnd) ? recurrenceEndDate : nil
                existing.subtasks = subtasks
                existing.delegatee = delegateeValue
                existing.followUpDate = followUp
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
                item.recurrence = recurrence
                item.recurrenceInterval = recurrenceInterval
                item.recurrenceEndDate = (recurrence != .none && hasRecurrenceEnd) ? recurrenceEndDate : nil
                item.subtasks = subtasks
                item.delegatee = delegateeValue
                item.followUpDate = followUp
                try store.save()
                syncNotification(for: item)
            }
            dismiss()
        } catch {
            errorMessage = "저장 실패: \(error.localizedDescription)"
        }
    }

    private func syncNotification(for item: TodoItem) {
        NotificationScheduler.cancel(id: item.id)
        NotificationScheduler.cancelFollowUp(id: item.id)
        let id = item.id
        let itemTitle = item.title
        let reason = item.llmReason
        let delegatee = item.delegatee
        let reminder = item.isDone ? nil : item.reminderDate
        let followUp = item.isDone ? nil : item.followUpDate
        guard reminder != nil || followUp != nil else { return }
        Task {
            // 권한 요청이 끝난 뒤에 예약해야 최초 사용 시 첫 알림이 유실되지 않는다.
            await NotificationScheduler.requestAuthorizationIfNeeded()
            if let reminder {
                NotificationScheduler.schedule(id: id, title: itemTitle, date: reminder, reason: reason)
            }
            if let followUp {
                NotificationScheduler.scheduleFollowUp(id: id, title: itemTitle, delegatee: delegatee, date: followUp)
            }
        }
    }
}
