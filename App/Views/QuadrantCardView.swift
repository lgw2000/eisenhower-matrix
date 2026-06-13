import SwiftUI
import MatrixCore

struct QuadrantCardView: View {
    @Environment(TodoStore.self) private var store
    @State private var touchPoint: CGPoint?
    @State private var joystickOffset: CGSize = .zero
    @State private var cardSize: CGSize = .zero
    let quadrant: Quadrant
    let items: [TodoItem]  // 미완료, 정렬 완료
    var onOpen: (Quadrant) -> Void = { _ in }

    private let joystickTravel: CGFloat = 13
    private let joystickTilt: Double = 3.4

    var body: some View {
        ClearGlassCard(tint: quadrant.tint, touchPoint: touchPoint) {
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
                        .foregroundStyle(.white.opacity(0.72))
                        .shadow(color: .black.opacity(0.18), radius: 1, y: 1)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { cardSize = proxy.size }
                    .onChange(of: proxy.size) { _, newSize in
                        cardSize = newSize
                    }
            }
        }
        .scaleEffect(touchPoint == nil ? 1 : 1.012)
        .rotation3DEffect(
            .degrees(Double(-joystickOffset.height / joystickTravel) * joystickTilt),
            axis: (x: 1, y: 0, z: 0))
        .rotation3DEffect(
            .degrees(Double(joystickOffset.width / joystickTravel) * joystickTilt),
            axis: (x: 0, y: 1, z: 0))
        .offset(joystickOffset)
        .zIndex(touchPoint == nil ? 0 : 1)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { value in
                    touchPoint = value.location
                    joystickOffset = joystickOffset(for: value.location, in: cardSize)
                }
                .onEnded { value in
                    let distance = hypot(value.translation.width, value.translation.height)
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.72)) {
                        touchPoint = nil
                        joystickOffset = .zero
                    }
                    if distance < 8 { onOpen(quadrant) }
                })
        .animation(.interactiveSpring(response: 0.18, dampingFraction: 0.74), value: joystickOffset)
        .animation(.snappy(duration: 0.12), value: touchPoint == nil)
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

    private func joystickOffset(for location: CGPoint, in size: CGSize) -> CGSize {
        guard size.width > 0, size.height > 0 else { return .zero }

        let halfWidth = max(1, size.width / 2)
        let halfHeight = max(1, size.height / 2)
        let x = (location.x - halfWidth) / halfWidth
        let y = (location.y - halfHeight) / halfHeight
        let distance = hypot(x, y)
        guard distance > 0 else { return .zero }

        let softenedDistance = sin(min(1, distance) * .pi / 2) * joystickTravel
        return CGSize(
            width: x / distance * softenedDistance,
            height: y / distance * softenedDistance)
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
