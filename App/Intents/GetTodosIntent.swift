import AppIntents
import MatrixCore
import SwiftUI

struct GetTodosIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 보기"
    static let description = IntentDescription("아이젠하워 매트릭스의 미완료 할 일을 알려줍니다.")

    @Parameter(title: "사분면")
    var quadrant: QuadrantAppEnum?

    static var parameterSummary: some ParameterSummary {
        Summary("할 일 보기") {
            \.$quadrant
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let store = TodoStore(container: try TodoStore.makeContainer())
        let items = store.incompleteTodos(in: quadrant?.quadrant)
        let snapshots = items.prefix(5).map(TodoSnapshot.init)

        guard !items.isEmpty else {
            return .result(dialog: "미완료 할 일이 없어요. 잘하고 있어요!",
                           view: TodoSnippetView(items: []))
        }
        let summary = snapshots
            .map { "\($0.quadrant.name): \($0.title)" }
            .joined(separator: ", ")
        return .result(dialog: "미완료 할 일이 \(items.count)개 있어요. \(summary)",
                       view: TodoSnippetView(items: Array(snapshots)))
    }
}

struct TodoSnippetView: View {
    let items: [TodoSnapshot]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if items.isEmpty {
                Text("모두 완료! 🎉").font(.headline)
            }
            ForEach(items) { item in
                HStack(spacing: 6) {
                    Circle().fill(item.quadrant.tint).frame(width: 8, height: 8)
                    Text(item.quadrant.name).font(.caption.bold()).foregroundStyle(item.quadrant.tint)
                    Text(item.title).font(.caption).lineLimit(1)
                }
            }
        }
        .padding()
    }
}
