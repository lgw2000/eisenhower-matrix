import AppIntents

struct MatrixShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddTodoIntent(),
            phrases: [
                "\(.applicationName)에 할 일 추가해줘",
                "\(.applicationName)에 추가해줘",
                "\(.applicationName) 할 일 추가"
            ],
            shortTitle: "할 일 추가",
            systemImageName: "plus.circle.fill"
        )
        AppShortcut(
            intent: GetTodosIntent(),
            phrases: [
                "\(.applicationName) 할 일 알려줘",
                "\(.applicationName) 오늘 할 일",
                "\(.applicationName)에서 뭐 해야 해"
            ],
            shortTitle: "할 일 보기",
            systemImageName: "list.bullet.circle.fill"
        )
    }
}
