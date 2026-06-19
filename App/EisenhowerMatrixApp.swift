import SwiftUI
import SwiftData
import MatrixCore

@main
struct EisenhowerMatrixApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store: TodoStore

    init() {
        // 영구 저장소 생성이 실패해도(디스크·스키마 문제) 앱이 죽지 않도록 인메모리로 폴백한다.
        // (App Group 불가 시엔 makeContainer 내부에서 로컬 저장소로 1차 폴백.)
        let container: ModelContainer
        var fallback = false
        do {
            container = try TodoStore.makeContainer()
        } catch {
            fallback = true
            container = try! TodoStore.makeContainer(inMemory: true)
        }
        _store = State(initialValue: TodoStore(container: container, usingFallbackStore: fallback))
    }

    var body: some Scene {
        WindowGroup {
            MatrixView()
                .environment(store)
                .modelContainer(store.container)
                .tint(ClaudePalette.accent)
        }
    }
}
