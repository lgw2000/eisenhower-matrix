import SwiftUI
import MatrixCore

struct QuadrantCardView: View {
    @Environment(TodoStore.self) private var store
    @Environment(\.colorScheme) private var scheme
    @State private var isTargeted = false
    let quadrant: Quadrant
    let items: [TodoItem]  // 미완료, 정렬 완료
    var onOpen: (Quadrant) -> Void = { _ in }
    var onAdd: (Quadrant) -> Void = { _ in }

    var body: some View {
        QuadrantCard(tint: quadrant.tint, isTargeted: isTargeted) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Circle()
                        .fill(quadrant.tint)
                        .frame(width: 8, height: 8)
                    Text(quadrant.name)
                        .font(.headline)
                        .foregroundStyle(ClaudePalette.ink(scheme))
                    Spacer()
                    Text("\(items.count)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(quadrant.tint)
                }
                Text(quadrant.subtitle)
                    .font(.caption2)
                    .foregroundStyle(ClaudePalette.secondaryInk(scheme))
                Divider()
                    .padding(.top, 2)
                ForEach(items.prefix(4)) { item in
                    TodoRowCompact(item: item)
                }
                if items.isEmpty {
                    Label("탭하여 추가", systemImage: "plus.circle")
                        .font(.caption)
                        .foregroundStyle(ClaudePalette.secondaryInk(scheme))
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            // 빈 사분면을 누르면 그 사분면으로 바로 추가, 항목이 있으면 상세 열기
            if items.isEmpty { onAdd(quadrant) } else { onOpen(quadrant) }
        }
        .dropDestination(for: String.self) { ids, _ in
            let uuids = ids.compactMap { UUID(uuidString: $0) }
            guard !uuids.isEmpty else { return false }
            // 드롭 트랜잭션이 끝난 뒤에 데이터를 변경한다. 드래그 세션 종료와 @Query 갱신이
            // 같은 런루프에서 겹치며 발생하던 멈춤(프리즈)을 방지.
            Task { @MainActor in
                var moved = false
                for id in uuids {
                    guard let item = store.todo(id: id), item.quadrant != quadrant else { continue }
                    try? store.move(item, to: quadrant)
                    moved = true
                }
                if moved { Haptics.move() }
            }
            return true
        } isTargeted: { isTargeted = $0 }
    }
}

struct TodoRowCompact: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem

    var body: some View {
        HStack(spacing: 7) {
            Button {
                TodoActions.toggle(item, store: store)
            } label: {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.quadrant.tint)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(item.isDone ? "완료 취소" : "완료")
            if item.pinnedAt != nil {
                Image(systemName: "pin.fill")
                    .font(.caption)
                    .foregroundStyle(ClaudePalette.accent)
            }
            Text(item.title)
                .font(.body)
                .strikethrough(item.isDone)
                .lineLimit(1)
            if item.recurrence != .none {
                Image(systemName: "repeat")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let p = item.subtaskProgress {
                Text("\(p.done)/\(p.total)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if item.isOverdue() {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.callout)
                    .foregroundStyle(.red)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())   // 행 전체 폭을 꾹누르기·드래그 영역으로
        // 롱프레스로 들어올릴 때·드래그 미리보기를 사각형 대신 둥근 모서리(곡면)로
        .contentShape(.dragPreview, RoundedRectangle(cornerRadius: 16, style: .continuous))
        .draggable(item.id.uuidString)
    }
}
