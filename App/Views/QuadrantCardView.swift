import SwiftUI
import MatrixCore

struct QuadrantCardView: View {
    @Environment(TodoStore.self) private var store
    let quadrant: Quadrant
    let items: [TodoItem]  // 미완료, 정렬 완료

    var body: some View {
        NavigationLink(value: quadrant) {
            ZStack {
                PaperPanel()
                    .padding(8)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(quadrant.name)
                            .font(.headline)
                            .foregroundStyle(quadrant.tint)
                        Spacer()
                        Text("\(items.count)")
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)
                    }
                    Text(quadrant.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Divider()
                    ForEach(items.prefix(4)) { item in
                        TodoRowCompact(item: item)
                    }
                    if items.isEmpty {
                        Text("비어 있음")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .buttonStyle(.plain)
        .glassSlab(tint: quadrant.tint)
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
