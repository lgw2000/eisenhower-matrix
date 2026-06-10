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
        StaticConfiguration(kind: "MatrixWidget", provider: StubProvider()) { _ in
            Text("매트릭스").containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("아이젠하워 매트릭스")
    }
}

struct StubEntry: TimelineEntry { let date: Date }

struct StubProvider: TimelineProvider {
    func placeholder(in context: Context) -> StubEntry { StubEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (StubEntry) -> Void) {
        completion(StubEntry(date: .now))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<StubEntry>) -> Void) {
        completion(Timeline(entries: [StubEntry(date: .now)], policy: .never))
    }
}
