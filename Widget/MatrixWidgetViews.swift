import MatrixCore
import SwiftUI
import WidgetKit

struct MatrixWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: MatrixEntry

    var body: some View {
        switch family {
        case .systemSmall:
            SmallMatrixView(snapshot: entry.snapshot)
        case .systemMedium:
            MediumMatrixView(snapshot: entry.snapshot)
        case .systemLarge:
            LargeMatrixView(snapshot: entry.snapshot)
        case .accessoryCircular:
            CircularAccessoryView(snapshot: entry.snapshot)
        case .accessoryRectangular:
            RectangularAccessoryView(snapshot: entry.snapshot)
        case .accessoryInline:
            InlineAccessoryView(snapshot: entry.snapshot)
        default:
            SmallMatrixView(snapshot: entry.snapshot)
        }
    }
}

// MARK: - 홈화면

struct SmallMatrixView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("즉시 실행", systemImage: "flame.fill")
                .font(.caption.bold())
                .foregroundStyle(.white)
            Text("\(snapshot.count(for: .q1))")
                .font(.system(size: 36, weight: .bold, design: .rounded))
            if let next = snapshot.top(for: .q1).first {
                Text(next.title)
                    .font(.caption2)
                    .lineLimit(2)
                    .foregroundStyle(.secondary)
            } else {
                Text("모두 완료!")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.systemBackground).opacity(0.45))
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: Color.red.opacity(0.85), location: 0),
                                .init(color: Color.red.opacity(0.30), location: 0.4),
                                .init(color: Color.red.opacity(0.04), location: 1)
                            ],
                            startPoint: .top, endPoint: .bottom))
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.08)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1)
            }
        }
        .widgetURL(DeepLink.quadrantURL(.q1))
    }
}

struct MediumMatrixView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow {
                quadrantCell(.q1)
                quadrantCell(.q2)
            }
            GridRow {
                quadrantCell(.q3)
                quadrantCell(.q4)
            }
        }
    }

    private func quadrantCell(_ q: Quadrant) -> some View {
        Link(destination: DeepLink.quadrantURL(q)) {
            HStack(spacing: 4) {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Text(q.name).font(.caption2.bold()).foregroundStyle(.white)
                        Text("\(snapshot.count(for: q))").font(.caption2).foregroundStyle(.white.opacity(0.85))
                    }
                    if let first = snapshot.top(for: q).first {
                        HStack(spacing: 3) {
                            Button(intent: ToggleTodoIntent(id: first.id)) {
                                Image(systemName: "circle")
                                    .font(.caption2)
                                    .frame(width: 24, height: 24)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(q.tint)
                            .accessibilityLabel("완료: \(first.title)")
                            Text(first.title).font(.caption2).lineLimit(1)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(5)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.systemBackground).opacity(0.45))
                    RoundedRectangle(cornerRadius: 10)
                        .fill(
                            LinearGradient(
                                stops: [
                                    .init(color: q.tint.opacity(0.90), location: 0),
                                    .init(color: q.tint.opacity(0.35), location: 0.45),
                                    .init(color: q.tint.opacity(0.05), location: 1)
                                ],
                                startPoint: .top, endPoint: .bottom))
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(
                            LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.08)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1)
                }
            }
        }
    }
}

struct LargeMatrixView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow {
                quadrantCell(.q1)
                quadrantCell(.q2)
            }
            GridRow {
                quadrantCell(.q3)
                quadrantCell(.q4)
            }
        }
    }

    private func quadrantCell(_ q: Quadrant) -> some View {
        Link(destination: DeepLink.quadrantURL(q)) {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(q.name).font(.caption.bold()).foregroundStyle(.white)
                    Spacer()
                    Text("\(snapshot.count(for: q))").font(.caption.bold()).foregroundStyle(.white.opacity(0.85))
                }
                ForEach(snapshot.top(for: q)) { item in
                    HStack(spacing: 4) {
                        Button(intent: ToggleTodoIntent(id: item.id)) {
                            Image(systemName: "circle")
                                .font(.caption2)
                                .frame(width: 24, height: 24)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(q.tint)
                        .accessibilityLabel("완료: \(item.title)")
                        Text(item.title).font(.caption2).lineLimit(1)
                    }
                }
                if snapshot.top(for: q).isEmpty {
                    Text("비어 있음").font(.caption2).foregroundStyle(.tertiary)
                }
                Spacer(minLength: 0)
            }
            .padding(6)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.systemBackground).opacity(0.45))
                    RoundedRectangle(cornerRadius: 10)
                        .fill(
                            LinearGradient(
                                stops: [
                                    .init(color: q.tint.opacity(0.90), location: 0),
                                    .init(color: q.tint.opacity(0.35), location: 0.45),
                                    .init(color: q.tint.opacity(0.05), location: 1)
                                ],
                                startPoint: .top, endPoint: .bottom))
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(
                            LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.08)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1)
                }
            }
        }
    }
}

// MARK: - 잠금화면

struct CircularAccessoryView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "flame.fill").font(.caption)
            Text("\(snapshot.count(for: .q1))").font(.title3.bold())
        }
        .widgetURL(DeepLink.quadrantURL(.q1))
    }
}

struct RectangularAccessoryView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let next = snapshot.nextUp {
                Text("다음: \(next.quadrant.name)").font(.caption2.bold())
                Text(next.title).font(.caption).lineLimit(2)
            } else {
                Text("모두 완료!").font(.caption.bold())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetURL(DeepLink.quadrantURL(.q1))
    }
}

struct InlineAccessoryView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        Group {
            if let next = snapshot.nextUp {
                Text("급한 일 \(snapshot.count(for: .q1))개 · \(next.title)")
            } else {
                Text("할 일 모두 완료")
            }
        }
        .widgetURL(DeepLink.quadrantURL(.q1))
    }
}
