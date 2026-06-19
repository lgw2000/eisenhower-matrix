import SwiftUI
import SwiftData
import Charts
import MatrixCore

/// 의사결정 습관 피드백 — 사분면 분포·완료 추이를 한눈에.
struct StatsView: View {
    @Environment(\.colorScheme) private var scheme
    @Query private var todos: [TodoItem]

    private var active: [TodoItem] { todos.filter { !$0.isDone } }
    private var done: [TodoItem] { todos.filter { $0.isDone } }

    private var doneThisWeek: Int {
        guard let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: .now) else { return 0 }
        return done.filter { ($0.completedAt ?? .distantPast) >= weekAgo }.count
    }

    private func activeCount(_ q: Quadrant) -> Int {
        active.filter { $0.quadrant == q }.count
    }

    var body: some View {
        List {
            Section("요약") {
                statRow("미완료", active.count)
                statRow("완료", done.count)
                statRow("이번 주 완료", doneThisWeek)
            }

            Section("사분면 분포 (미완료)") {
                Chart(Quadrant.allCases) { q in
                    BarMark(
                        x: .value("개수", activeCount(q)),
                        y: .value("사분면", q.name),
                        height: .fixed(16)
                    )
                    .cornerRadius(8)   // 알약형으로 둥글게
                    .foregroundStyle(
                        LinearGradient(
                            colors: [q.tint.opacity(0.5), q.tint],
                            startPoint: .leading, endPoint: .trailing))
                    .annotation(position: .trailing) {
                        Text("\(activeCount(q))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(q.tint)
                    }
                }
                .chartXAxis(.hidden)
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisValueLabel()   // 격자선·눈금 없이 라벨만
                    }
                }
                .frame(height: 190)
                .padding(.vertical, 8)
            }

            if activeCount(.q1) >= Tuning.q1OverloadThreshold {
                Section {
                    Label("‘즉시 실행’이 많습니다. 급한 불 끄기에 쫓기고 있을 수 있어요. ‘계획(중요)’에 시간을 확보해보세요.",
                          systemImage: "flame.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(AmbientBackground())
        .navigationTitle("통계")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func statRow(_ label: String, _ value: Int) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text("\(value)")
                .font(.headline)
                .foregroundStyle(ClaudePalette.accent)
        }
    }
}
