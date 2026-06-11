import Foundation
import MatrixCore
import WidgetKit

struct MatrixEntry: TimelineEntry {
    let date: Date
    let snapshot: MatrixSnapshot
}

struct MatrixProvider: TimelineProvider {
    func placeholder(in context: Context) -> MatrixEntry {
        MatrixEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (MatrixEntry) -> Void) {
        completion(MatrixEntry(date: .now, snapshot: context.isPreview ? .placeholder : MatrixSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MatrixEntry>) -> Void) {
        let entry = MatrixEntry(date: .now, snapshot: MatrixSnapshot.load())
        // 데이터 변경 시 앱/인텐트가 reloadAllTimelines()를 호출하므로 시간 기반 갱신은 1시간이면 충분.
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}
