import SwiftUI
import MatrixCore

struct QuadrantCardView: View {
    @Environment(TodoStore.self) private var store
    let quadrant: Quadrant
    let items: [TodoItem]  // 미완료, 정렬 완료

    var body: some View {
        NavigationLink(value: quadrant) {
            InkGlassCard(tint: quadrant.tint) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(quadrant.name)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
                        Spacer()
                        Text("\(items.count)")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white.opacity(0.9))
                            .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
                    }
                    Text(quadrant.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.85))
                        .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
                    Divider()
                        .padding(.top, 2)
                    ForEach(items.prefix(4)) { item in
                        TodoRowCompact(item: item)
                    }
                    if items.isEmpty {
                        Text("비어 있음")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .buttonStyle(.plain)
        .dropDestination(for: String.self) { ids, _ in
            var moved = false
            for idString in ids {
                guard let id = UUID(uuidString: idString),
                      let item = store.todo(id: id),
                      item.quadrant != quadrant else { continue }
                try? store.move(item, to: quadrant)
                moved = true
            }
            return moved
        }
    }
}

struct TodoRowCompact: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem

    var body: some View {
        HStack(spacing: 6) {
            Button {
                TodoActions.toggle(item, store: store)
            } label: {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.quadrant.tint)
            }
            .buttonStyle(.borderless)
            Text(item.title)
                .font(.caption)
                .strikethrough(item.isDone)
                .lineLimit(1)
            if item.isOverdue() {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.caption2)
                    .foregroundStyle(.red)
            }
        }
        .draggable(item.id.uuidString)
    }
}
