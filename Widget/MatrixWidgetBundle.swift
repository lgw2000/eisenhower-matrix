import SwiftUI
import WidgetKit

@main
struct MatrixWidgetBundle: WidgetBundle {
    var body: some Widget {
        MatrixWidget()
    }
}

struct MatrixWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MatrixWidget", provider: MatrixProvider()) { entry in
            MatrixWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    Color.clear
                }
        }
        .configurationDisplayName("아이젠하워 매트릭스")
        .description("사분면별 할 일을 한눈에 보고 완료를 체크합니다.")
        .contentMarginsDisabled()
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryCircular, .accessoryRectangular, .accessoryInline
        ])
    }
}
