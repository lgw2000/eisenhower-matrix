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

private enum WidgetLiquidGlassOptics {
    static let parameterStrength = 0.75
    static let specularOpacity = 0.25
    static let specularSaturation = 0.75
    static let colorReflectionStrength = 3.5
    static let whiteSpecularStrength = 2.4
    static let paperEmissionStrength = 0.72
    static let refractionLevel = 0.0
    static let progressiveBlurStrength = 0.0
    static let glassBackgroundOpacity = 0.0

    static func innerRadius(outer: CGFloat, bezelWidth: CGFloat) -> CGFloat {
        max(8, outer - bezelWidth)
    }

    static func convexSquircleHeight(_ x: Double) -> Double {
        pow(max(0, 1 - pow(1 - x, 4)), 0.25)
    }

    static func rimOpacity(sample: Int, sampleCount: Int) -> Double {
        let x = (Double(sample) + 0.5) / Double(sampleCount)
        let delta = 0.01
        let left = convexSquircleHeight(max(0, x - delta))
        let right = convexSquircleHeight(min(1, x + delta))
        let slope = abs((right - left) / (2 * delta))
        let normalized = min(1, slope / 3.6)
        return 0.04 + normalized * 0.18
    }

    static func lightAxis() -> (start: UnitPoint, end: UnitPoint) {
        let angle: CGFloat = -.pi / 3
        let x = cos(angle) * 0.5
        let y = sin(angle) * 0.5
        return (
            UnitPoint(x: 0.5 - x, y: 0.5 - y),
            UnitPoint(x: 0.5 + x, y: 0.5 + y)
        )
    }
}

struct WidgetLiquidGlassOpticsLayer: View {
    let tint: Color
    var cornerRadius: CGFloat
    var bezelWidth: CGFloat
    var strength: Double = 1

    private let sampleCount = 7

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        let axis = WidgetLiquidGlassOptics.lightAxis()
        ZStack {
            ForEach(0..<sampleCount, id: \.self) { sample in
                let inset = CGFloat(sample) * max(0.7, bezelWidth / CGFloat(sampleCount))
                let opacity = WidgetLiquidGlassOptics.rimOpacity(sample: sample, sampleCount: sampleCount)
                    * WidgetLiquidGlassOptics.parameterStrength
                    * WidgetLiquidGlassOptics.specularOpacity
                    * strength
                RoundedRectangle(cornerRadius: max(1, cornerRadius - inset), style: .continuous)
                    .inset(by: inset)
                    .strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(color: tint.opacity(opacity * WidgetLiquidGlassOptics.specularSaturation), location: 0),
                                .init(color: tint.opacity(opacity * WidgetLiquidGlassOptics.colorReflectionStrength * WidgetLiquidGlassOptics.specularSaturation), location: 0.16),
                                .init(color: .white.opacity(opacity * 1.85 * WidgetLiquidGlassOptics.whiteSpecularStrength), location: 0.34),
                                .init(color: .white.opacity(opacity * 0.34 * WidgetLiquidGlassOptics.whiteSpecularStrength), location: 0.58),
                                .init(color: tint.opacity(opacity * 1.25 * WidgetLiquidGlassOptics.colorReflectionStrength * WidgetLiquidGlassOptics.specularSaturation), location: 1)
                            ],
                            startPoint: axis.start,
                            endPoint: axis.end),
                        lineWidth: sample == 0 ? 1.5 : 0.8)
            }
            shape
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            .white.opacity(0.42 * WidgetLiquidGlassOptics.specularOpacity * WidgetLiquidGlassOptics.whiteSpecularStrength * strength),
                            tint.opacity(0.40 * WidgetLiquidGlassOptics.parameterStrength * WidgetLiquidGlassOptics.specularOpacity * WidgetLiquidGlassOptics.specularSaturation * WidgetLiquidGlassOptics.colorReflectionStrength * strength),
                            .clear
                        ],
                        startPoint: axis.start,
                        endPoint: .center),
                    lineWidth: 0.9)
        }
        .saturation(WidgetLiquidGlassOptics.specularSaturation)
    }
}

struct WidgetQuadrantLightLayer: View {
    @Environment(\.colorScheme) private var colorScheme
    let tint: Color
    var cornerRadius: CGFloat
    var glassPadding: CGFloat

    private var isDark: Bool { colorScheme == .dark }
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        let strength = WidgetLiquidGlassOptics.paperEmissionStrength
        ZStack {
            shape
                .strokeBorder(
                    tint.opacity((isDark ? 0.32 : 0.42) * strength),
                    lineWidth: glassPadding * 2.8)
                .blur(radius: glassPadding * 1.15)
            shape
                .strokeBorder(
                    tint.opacity((isDark ? 0.18 : 0.30) * strength),
                    lineWidth: max(1, glassPadding * 0.42))
            shape
                .inset(by: glassPadding * 0.5)
                .strokeBorder(
                    tint.opacity((isDark ? 0.10 : 0.16) * strength),
                    lineWidth: max(1, glassPadding * 0.55))
        }
        .clipShape(shape)
    }
}

struct WidgetLiquidGlassPane<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let tint: Color
    var cornerRadius: CGFloat
    var contentPadding: CGFloat
    @ViewBuilder var content: () -> Content

    private var isDark: Bool { colorScheme == .dark }
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        ZStack {
            shape
                .fill(Color(.systemBackground).opacity(WidgetLiquidGlassOptics.glassBackgroundOpacity))
            content()
                .padding(contentPadding)
            WidgetQuadrantLightLayer(
                tint: tint,
                cornerRadius: cornerRadius,
                glassPadding: contentPadding)
                .allowsHitTesting(false)
            shape
                .fill(
                    LinearGradient(
                        colors: [
                            .white.opacity(isDark ? 0.05 : 0.11),
                            .clear,
                            .white.opacity(isDark ? 0.02 : 0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing))
                .allowsHitTesting(false)
            WidgetLiquidGlassOpticsLayer(
                tint: tint,
                cornerRadius: cornerRadius,
                bezelWidth: contentPadding + 2,
                strength: 1)
                .allowsHitTesting(false)
        }
        .clipShape(shape)
        .shadow(color: .black.opacity(isDark ? 0.18 : 0.08), radius: 8, y: 4)
    }
}

struct WidgetQuadrantPaperBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    let quadrant: Quadrant
    var cornerRadius: CGFloat

    private var isDark: Bool { colorScheme == .dark }
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        ZStack {
            shape
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: quadrant.tint.opacity(isDark ? 0.92 : 0.86), location: 0),
                            .init(color: quadrant.tint.opacity(isDark ? 0.52 : 0.44), location: 0.50),
                            .init(color: Color(.systemBackground).opacity(isDark ? 0.14 : 0.38), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom))
            shape
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(isDark ? 0.05 : 0.18), .clear],
                        startPoint: .topLeading,
                        endPoint: .center))
            shape
                .strokeBorder(.white.opacity(isDark ? 0.10 : 0.24), lineWidth: 0.7)
        }
    }
}

// MARK: - 홈화면

struct SmallMatrixView: View {
    let snapshot: MatrixSnapshot
    private let glassRadius: CGFloat = 28
    private let bezelWidth: CGFloat = 5

    var body: some View {
        WidgetLiquidGlassPane(tint: Quadrant.q1.tint, cornerRadius: glassRadius, contentPadding: bezelWidth) {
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
            .padding(12)
            .background {
                WidgetQuadrantPaperBackground(
                    quadrant: .q1,
                    cornerRadius: WidgetLiquidGlassOptics.innerRadius(outer: glassRadius, bezelWidth: bezelWidth))
            }
        }
        .padding(10)
        .widgetURL(DeepLink.quadrantURL(.q1))
    }
}

struct MediumMatrixView: View {
    let snapshot: MatrixSnapshot
    private let cellGlassRadius: CGFloat = 24
    private let cellBezelWidth: CGFloat = 4

    var body: some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            GridRow {
                quadrantCell(.q1)
                quadrantCell(.q2)
            }
            GridRow {
                quadrantCell(.q3)
                quadrantCell(.q4)
            }
        }
        .padding(10)
    }

    private func quadrantCell(_ q: Quadrant) -> some View {
        Link(destination: DeepLink.quadrantURL(q)) {
            WidgetLiquidGlassPane(tint: q.tint, cornerRadius: cellGlassRadius, contentPadding: cellBezelWidth) {
                HStack(spacing: 4) {
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 3) {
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
                                if first.isPinned {
                                    Image(systemName: "pin.fill").font(.system(size: 8)).foregroundStyle(.secondary)
                                }
                                if first.isRecurring {
                                    Image(systemName: "repeat").font(.system(size: 8)).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background {
                    WidgetQuadrantPaperBackground(
                        quadrant: q,
                        cornerRadius: WidgetLiquidGlassOptics.innerRadius(
                            outer: cellGlassRadius,
                            bezelWidth: cellBezelWidth))
                }
            }
        }
    }
}

struct LargeMatrixView: View {
    let snapshot: MatrixSnapshot
    private let cellGlassRadius: CGFloat = 28
    private let cellBezelWidth: CGFloat = 5

    var body: some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            GridRow {
                quadrantCell(.q1)
                quadrantCell(.q2)
            }
            GridRow {
                quadrantCell(.q3)
                quadrantCell(.q4)
            }
        }
        .padding(10)
    }

    private func quadrantCell(_ q: Quadrant) -> some View {
        Link(destination: DeepLink.quadrantURL(q)) {
            WidgetLiquidGlassPane(tint: q.tint, cornerRadius: cellGlassRadius, contentPadding: cellBezelWidth) {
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
                            if item.isPinned {
                                Image(systemName: "pin.fill").font(.system(size: 8)).foregroundStyle(.secondary)
                            }
                            if item.isRecurring {
                                Image(systemName: "repeat").font(.system(size: 8)).foregroundStyle(.secondary)
                            }
                            if item.subtaskTotal > 0 {
                                Text("\(item.subtaskDone)/\(item.subtaskTotal)")
                                    .font(.system(size: 8)).foregroundStyle(.secondary)
                            }
                        }
                    }
                    if snapshot.top(for: q).isEmpty {
                        Text("비어 있음").font(.caption2).foregroundStyle(.tertiary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background {
                    WidgetQuadrantPaperBackground(
                        quadrant: q,
                        cornerRadius: WidgetLiquidGlassOptics.innerRadius(
                            outer: cellGlassRadius,
                            bezelWidth: cellBezelWidth))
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
