import SwiftUI
import SwiftData
import MatrixCore

@main
struct EisenhowerMatrixApp: App {
    @State private var store: TodoStore

    init() {
        // 컨테이너 없이는 앱이 동작할 수 없으므로 실패 시 즉시 크래시가 낫다.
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
