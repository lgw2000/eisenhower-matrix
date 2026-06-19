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
                "\(.applicationName)에서 뭐 해야 해"
            ],
            shortTitle: "할 일 보기",
            systemImageName: "list.bullet.circle.fill"
        )
        AppShortcut(
            intent: GetTodayIntent(),
            phrases: [
                "\(.applicationName) 오늘 할 일",
                "\(.applicationName)에서 오늘 뭐 해",
                "\(.applicationName) 오늘 일정"
            ],
            shortTitle: "오늘 할 일",
            systemImageName: "sun.max.fill"
        )
        AppShortcut(
            intent: AddToInboxIntent(),
            phrases: [
                "\(.applicationName) 인박스에 담아줘",
                "\(.applicationName)에 빠르게 담아줘"
            ],
            shortTitle: "인박스에 담기",
            systemImageName: "tray.and.arrow.down.fill"
        )
        AppShortcut(
            intent: CompleteTodoIntent(),
            phrases: [
                "\(.applicationName) 할 일 완료",
                "\(.applicationName)에서 완료해줘",
                "\(.applicationName)에서 \(\.$todo) 완료"
            ],
            shortTitle: "할 일 완료",
            systemImageName: "checkmark.circle.fill"
        )
        AppShortcut(
            intent: FindTodosIntent(),
            phrases: [
                "\(.applicationName) 할 일 찾아줘",
                "\(.applicationName) 할 일 검색"
            ],
            shortTitle: "할 일 찾기",
            systemImageName: "magnifyingglass.circle.fill"
        )
        AppShortcut(
            intent: DeferTodoIntent(),
            phrases: [
                "\(.applicationName) 할 일 미뤄줘",
                "\(.applicationName)에서 \(\.$todo) 미뤄줘"
            ],
            shortTitle: "마감 미루기",
            systemImageName: "clock.arrow.circlepath"
        )
        AppShortcut(
            intent: MoveTodoIntent(),
            phrases: [
                "\(.applicationName) 할 일 옮겨줘",
                "\(.applicationName)에서 사분면 이동"
            ],
            shortTitle: "사분면 이동",
            systemImageName: "arrow.left.arrow.right.circle.fill"
        )
        AppShortcut(
            intent: MatrixOverviewIntent(),
            phrases: [
                "\(.applicationName) 현황 알려줘",
                "\(.applicationName) 매트릭스 현황",
                "\(.applicationName) 상태 알려줘"
            ],
            shortTitle: "매트릭스 현황",
            systemImageName: "square.grid.2x2.fill"
        )
        AppShortcut(
            intent: OpenInboxIntent(),
            phrases: [
                "\(.applicationName) 인박스 열어줘",
                "\(.applicationName) 인박스 보여줘"
            ],
            shortTitle: "인박스 열기",
            systemImageName: "tray.full.fill"
        )
    }
}
