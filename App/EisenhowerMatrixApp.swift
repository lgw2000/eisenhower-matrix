import SwiftUI
import SwiftData
import MatrixCore

@main
struct EisenhowerMatrixApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store: TodoStore

    init() {
        // 스키마 손상 등 복구 불가능한 실패만 여기 도달한다 (App Group 불가 시엔 로컬 폴백).
        let container = try! TodoStore.makeContainer()
        _store = State(initialValue: TodoStore(container: container))
    }

    var body: some Scene {
        WindowGroup {
            MatrixView()
                .environment(store)
                .modelContainer(store.container)
        }
    }
}
