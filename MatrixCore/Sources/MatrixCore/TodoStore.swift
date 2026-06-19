import Foundation
import Observation
import SwiftData
import os
#if os(iOS)
import WidgetKit
#endif

/// 삭제된 할 일의 스냅샷 — '되돌리기'로 원래 상태 그대로 복원하기 위한 값.
public struct DeletedTodo: Identifiable, Sendable {
    public let id: UUID
    public let title: String
    let quadrant: Quadrant
    let note: String
    let dueDate: Date?
    public let reminderDate: Date?
    let tags: [String]
    public let llmReason: String?
    let sortIndex: Int?
    let pinnedAt: Date?
    let recurrence: Recurrence
    let recurrenceInterval: Int
    let recurrenceEndDate: Date?
    let subtasks: [Subtask]
    let needsReview: Bool
    let wasAutoPromoted: Bool
    public let delegatee: String
    public let followUpDate: Date?
    let createdAt: Date
    public let isDone: Bool
    let completedAt: Date?

    init(_ item: TodoItem) {
        id = item.id; title = item.title; quadrant = item.quadrant; note = item.note
        dueDate = item.dueDate; reminderDate = item.reminderDate; tags = item.tags
        llmReason = item.llmReason; sortIndex = item.sortIndex; pinnedAt = item.pinnedAt
        recurrence = item.recurrence; recurrenceInterval = item.recurrenceInterval
        recurrenceEndDate = item.recurrenceEndDate
        subtasks = item.subtasks; needsReview = item.needsReview
        wasAutoPromoted = item.wasAutoPromoted
        delegatee = item.delegatee; followUpDate = item.followUpDate
        createdAt = item.createdAt; isDone = item.isDone; completedAt = item.completedAt
    }
}

/// 스키마 버전 — 향후 커스텀 마이그레이션을 위한 발판 (현재 V1만, 동작 변화 없음).
public enum MatrixSchemaV1: VersionedSchema {
    public static var versionIdentifier = Schema.Version(1, 0, 0)
    public static var models: [any PersistentModel.Type] { [TodoItem.self] }
}

public enum MatrixMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] { [MatrixSchemaV1.self] }
    public static var stages: [MigrationStage] { [] }
}

@MainActor
@Observable
public final class TodoStore {
    public let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    /// 가장 최근 삭제 항목 (되돌리기 토스트용). 복원·만료 시 nil.
    public var pendingUndo: DeletedTodo?
    /// 영구 저장소 로드 실패로 인메모리 폴백 중인지 — 경고 배너 표시용.
    public var usingFallbackStore: Bool
    /// 일시적 안내 메시지(예: 반복 일정 다음 회차로 굴림) — 토스트로 표시.
    public var infoMessage: String?

    public init(container: ModelContainer, usingFallbackStore: Bool = false) {
        self.container = container
        self.usingFallbackStore = usingFallbackStore
    }

    /// App Group 컨테이너(기본) 또는 인메모리(테스트) 컨테이너 생성.
    /// nonisolated: 위젯 TimelineProvider 등 어떤 스레드에서든 호출 가능.
    public nonisolated static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(versionedSchema: MatrixSchemaV1.self)
        let config: ModelConfiguration
        if inMemory {
            config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        } else if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppGroup.id) != nil {
            // App Group 권한이 있을 때만 shared container 사용
            config = ModelConfiguration(schema: schema, groupContainer: .identifier(AppGroup.id))
        } else {
            // 시뮬레이터 비서명 환경 등 App Group 접근 불가 시 기본 경로 사용
            Logger(subsystem: "com.example.eisenhower", category: "store")
                .fault("App Group \(AppGroup.id, privacy: .public) 사용 불가 — 로컬 저장소로 폴백. 위젯과 데이터가 공유되지 않습니다.")
            config = ModelConfiguration(schema: schema)
        }
        return try ModelContainer(for: schema, migrationPlan: MatrixMigrationPlan.self, configurations: [config])
    }

    @discardableResult
    public func add(title: String,
                    quadrant: Quadrant,
                    note: String = "",
                    dueDate: Date? = nil,
                    reminderDate: Date? = nil,
                    tags: [String] = [],
                    llmReason: String? = nil) throws -> TodoItem {
        let item = TodoItem(title: title, quadrant: quadrant, note: note,
                            dueDate: dueDate, reminderDate: reminderDate,
                            tags: tags, llmReason: llmReason)
        context.insert(item)
        try save()
        return item
    }

    public func toggleDone(_ item: TodoItem) throws {
        item.isDone.toggle()
        item.completedAt = item.isDone ? .now : nil
        try save()
    }

    @discardableResult
    public func toggleDone(id: UUID) throws -> TodoItem? {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == id })
        guard let item = try context.fetch(descriptor).first else { return nil }
        try toggleDone(item)
        return item
    }

    public func delete(_ item: TodoItem) throws {
        context.delete(item)
        try save()
    }

    /// 삭제하되 되돌리기용 스냅샷을 보관한다.
    public func deleteWithUndo(_ item: TodoItem) throws {
        pendingUndo = DeletedTodo(item)
        context.delete(item)
        try save()
    }

    /// 스냅샷으로 원래 id·상태 그대로 복원한다.
    public func restore(_ s: DeletedTodo) throws {
        let item = TodoItem(title: s.title, quadrant: s.quadrant, note: s.note,
                            dueDate: s.dueDate, reminderDate: s.reminderDate, tags: s.tags,
                            llmReason: s.llmReason, sortIndex: s.sortIndex, pinnedAt: s.pinnedAt,
                            recurrence: s.recurrence,
                            recurrenceInterval: s.recurrenceInterval,
                            recurrenceEndDate: s.recurrenceEndDate,
                            subtasks: s.subtasks,
                            needsReview: s.needsReview,
                            wasAutoPromoted: s.wasAutoPromoted,
                            delegatee: s.delegatee,
                            followUpDate: s.followUpDate,
                            createdAt: s.createdAt)
        item.id = s.id
        item.isDone = s.isDone
        item.completedAt = s.completedAt
        context.insert(item)
        try save()
        pendingUndo = nil
    }

    /// 반복 일정: 완료 대신 다음 회차로 굴린다.
    /// - 간격(recurrenceInterval)만큼 더하고, 지난 회차는 건너뛰어 다음 '미래' 회차로 맞춘다.
    /// - 마감↔알림 간격은 그대로 유지한다.
    /// - 반복 종료일을 넘기면 더 굴리지 않고 완료 처리한다.
    public func advanceRecurrence(_ item: TodoItem) throws {
        guard let comp = item.recurrence.component else { return }
        let cal = Calendar.current
        let step = max(1, item.recurrenceInterval)
        let now = Date.now

        func nextFuture(_ start: Date, notBefore floor: Date) -> Date? {
            var d = start
            repeat {
                guard let n = cal.date(byAdding: comp, value: step, to: d) else { return nil }
                d = n
            } while d < floor
            return d
        }

        if let originalDue = item.dueDate {
            guard let newDue = nextFuture(originalDue, notBefore: cal.startOfDay(for: now)) else { return }
            if let end = item.recurrenceEndDate, newDue > end {
                item.isDone = true; item.completedAt = now; try save(); return
            }
            if let rem = item.reminderDate {   // 마감↔알림 간격 유지
                item.reminderDate = newDue.addingTimeInterval(rem.timeIntervalSince(originalDue))
            }
            item.dueDate = newDue
        } else if let originalRem = item.reminderDate {
            guard let newRem = nextFuture(originalRem, notBefore: now) else { return }
            if let end = item.recurrenceEndDate, newRem > end {
                item.isDone = true; item.completedAt = now; try save(); return
            }
            item.reminderDate = newRem
        } else {
            return  // 마감·알림 둘 다 없으면 반복 의미 없음
        }

        item.subtasks = item.subtasks.map { Subtask(id: $0.id, title: $0.title, isDone: false) }
        item.isDone = false
        item.completedAt = nil
        try save()
    }

    /// 토글하되 반복 일정이면 완료 대신 다음 회차로 굴린다. 앱·위젯 공통 진입점.
    /// 반환: '완료' 처리됐으면 true, 다음 회차로 굴렸으면 false.
    @discardableResult
    public func completeOrAdvance(_ item: TodoItem) throws -> Bool {
        if !item.isDone, item.recurrence != .none, item.dueDate != nil || item.reminderDate != nil {
            try advanceRecurrence(item)
            return false
        }
        try toggleDone(item)
        return item.isDone
    }

    public func clearUndo() {
        pendingUndo = nil
    }

    /// id로 항목 조회 (알림 액션·딥링크·드래그에서 사용).
    public func todo(id: UUID) -> TodoItem? {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == id })
        return (try? context.fetch(descriptor))?.first
    }

    /// 사분면 이동 (드래그&드롭·승격 제안에서 사용).
    public func move(_ item: TodoItem, to quadrant: Quadrant) throws {
        item.quadrant = quadrant
        try save()
    }

    /// 마감 임박(오늘·내일·지남)한 Q2(계획) 항목을 Q1(즉시 실행)으로 자동 승격한다.
    /// 한 번 승격된 항목(wasAutoPromoted)은 다시 건드리지 않아 사용자의 수동 변경을 존중한다.
    /// 반환: 이번에 승격된 개수.
    @discardableResult
    public func autoPromoteDueSoon(withinDays days: Int) throws -> Int {
        let cal = Calendar.current
        guard let cutoff = cal.date(byAdding: .day, value: days + 1, to: cal.startOfDay(for: .now)) else { return 0 }
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { !$0.isDone })
        let items = (try? context.fetch(descriptor)) ?? []
        var promoted = 0
        for item in items where item.quadrant == .q2 && !item.wasAutoPromoted {
            guard let due = item.dueDate, due < cutoff else { continue }
            item.quadrant = .q1
            item.wasAutoPromoted = true
            promoted += 1
        }
        if promoted > 0 { try save() }
        return promoted
    }

    /// '제거'(Q4)에서 N일 넘게 머문 미완료 항목을 완료(보관) 처리한다.
    /// 완료 보관함으로 들어가므로 되살릴 수 있다. 반환: 보관된 개수.
    @discardableResult
    public func autoArchiveStaleQ4(olderThanDays days: Int) throws -> Int {
        let cal = Calendar.current
        guard let cutoff = cal.date(byAdding: .day, value: -days, to: cal.startOfDay(for: .now)) else { return 0 }
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { !$0.isDone })
        let items = (try? context.fetch(descriptor)) ?? []
        var archived = 0
        for item in items where item.quadrant == .q4 && item.createdAt < cutoff {
            item.isDone = true
            item.completedAt = .now
            archived += 1
        }
        if archived > 0 { try save() }
        return archived
    }

    /// 전체 할 일을 JSON 백업 데이터로 내보낸다.
    public func exportData() throws -> Data {
        let items = (try? context.fetch(FetchDescriptor<TodoItem>())) ?? []
        let backup = TodoBackup(exportedAt: .now, todos: items.map(TodoDTO.init))
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try enc.encode(backup)
    }

    /// JSON 백업을 가져온다. replace=true면 기존 전체 삭제 후 복원, false면 새 id만 병합. 반환: 추가된 개수.
    @discardableResult
    public func importData(_ data: Data, replace: Bool) throws -> Int {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        let backup = try dec.decode(TodoBackup.self, from: data)
        if replace {
            for item in (try? context.fetch(FetchDescriptor<TodoItem>())) ?? [] {
                context.delete(item)
            }
        }
        var added = 0
        for dto in backup.todos {
            if !replace, todo(id: dto.id) != nil { continue }  // 병합: 기존 id 건너뜀
            context.insert(dto.makeItem())
            added += 1
        }
        try save()
        return added
    }

    /// 상단 고정 토글. 고정 시 현재 시각을 기록하고, 해제 시 nil 로 되돌린다.
    public func togglePin(_ item: TodoItem) throws {
        item.pinnedAt = (item.pinnedAt == nil) ? .now : nil
        try save()
    }

    /// 목록 내 수동 재정렬 (드래그). 전달된 표시 순서를 기준으로 0,1,2… sortIndex 를 부여한다.
    public func reorder(_ ordered: [TodoItem], fromOffsets source: IndexSet, toOffset destination: Int) throws {
        var arr = ordered
        arr.move(fromOffsets: source, toOffset: destination)
        for (index, item) in arr.enumerated() {
            item.sortIndex = index
        }
        try save()
    }

    public func incompleteTodos(in quadrant: Quadrant? = nil) -> [TodoItem] {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { !$0.isDone })
        let items = (try? context.fetch(descriptor)) ?? []
        if let quadrant {
            return TodoSorting.displayOrder(items.filter { $0.quadrant == quadrant })
        }
        return TodoSorting.priorityOrder(items)
    }

    /// 완료 항목까지 포함한 전체 할 일(인텐트 '할 일 찾기'의 완료 포함 옵션용).
    public func allTodos(in quadrant: Quadrant? = nil) -> [TodoItem] {
        let items = (try? context.fetch(FetchDescriptor<TodoItem>())) ?? []
        if let quadrant {
            return TodoSorting.displayOrder(items.filter { $0.quadrant == quadrant })
        }
        return TodoSorting.priorityOrder(items)
    }

    /// 변경 저장 + 위젯 갱신. 편집 화면에서 모델을 직접 수정한 뒤에도 호출한다.
    public func save() throws {
        try context.save()
        reloadWidgets()
    }

    private func reloadWidgets() {
        #if os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
