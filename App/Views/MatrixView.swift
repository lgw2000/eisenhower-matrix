import SwiftUI
import SwiftData
import MatrixCore

struct MatrixView: View {
    @Environment(TodoStore.self) private var store
    @Environment(\.colorScheme) private var scheme
    @Query(sort: \TodoItem.createdAt) private var todos: [TodoItem]
    @State private var selectedTag: String?
    @State private var showingAdd = false
    @State private var showingSettings = false
    @State private var showingCompleted = false
    @State private var showingReview = false
    @State private var showingStats = false
    @State private var addQuadrant: Quadrant = .q2
    @State private var searchText = ""
    @State private var editingFromSearch: TodoItem?
    @State private var path: [Quadrant] = []
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(SettingsKeys.morningSummaryEnabled, store: AppSettings.shared.defaults)
    private var morningSummaryEnabled = false
    @AppStorage(SettingsKeys.morningSummaryHour, store: AppSettings.shared.defaults)
    private var morningSummaryHour = 8

    /// Q1(즉시 실행)이 이 수 이상이면 '불끄기 과부하' 경고를 띄운다.
    private let q1OverloadThreshold = Tuning.q1OverloadThreshold
    @AppStorage(SettingsKeys.weeklyReviewEnabled, store: AppSettings.shared.defaults)
    private var weeklyReviewEnabled = false
    @AppStorage(SettingsKeys.onboardingDone, store: AppSettings.shared.defaults)
    private var onboardingDone = false
    @AppStorage(SettingsKeys.autoPromoteEnabled, store: AppSettings.shared.defaults)
    private var autoPromoteEnabled = true
    @AppStorage(SettingsKeys.autoArchiveEnabled, store: AppSettings.shared.defaults)
    private var autoArchiveEnabled = false
    @State private var showingOnboarding = false
    @State private var showingFocus = false
    /// OpenIntent(Siri/단축어)가 남긴 화면 이동 요청을 관찰한다.
    @State private var navigator = AppNavigator.shared

    private var inboxCount: Int {
        todos.filter { $0.needsReview && !$0.isDone }.count
    }

    private var filtered: [TodoItem] {
        guard let tag = selectedTag else { return todos }
        return todos.filter { $0.tags.contains(tag) }
    }

    private var allTags: [String] {
        Array(Set(todos.flatMap(\.tags))).sorted()
    }

    private var searchResults: [TodoItem] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        let matches = todos.filter { item in
            item.title.localizedCaseInsensitiveContains(query) ||
            item.note.localizedCaseInsensitiveContains(query) ||
            item.tags.contains { $0.localizedCaseInsensitiveContains(query) } ||
            item.subtasks.contains { $0.title.localizedCaseInsensitiveContains(query) }
        }
        return TodoSorting.priorityOrder(matches.filter { !$0.isDone })
            + matches.filter(\.isDone)
    }

    private func items(in quadrant: Quadrant) -> [TodoItem] {
        TodoSorting.displayOrder(filtered.filter { $0.quadrant == quadrant && !$0.isDone })
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 8) {
                if store.usingFallbackStore {
                    fallbackBanner
                }
                if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                    searchResultsList
                } else {
                    if inboxCount > 0 {
                        inboxBanner
                    }
                    if items(in: .q1).count >= q1OverloadThreshold {
                        q1OverloadBanner
                    }
                    if !allTags.isEmpty {
                        tagFilterBar
                    }
                    matrixGrid
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(AmbientBackground())
            .undoToast()
            .infoToast()
            .onReceive(NotificationCenter.default.publisher(for: .openReview)) { _ in
                showingReview = true
            }
            .searchable(text: $searchText, prompt: "제목·메모·태그 검색")
            .navigationTitle("D.Matrix")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Quadrant.self) { quadrant in
                QuadrantDetailView(quadrant: quadrant)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            showingFocus = true
                        } label: {
                            Label("오늘", systemImage: "sun.max")
                        }
                        Button {
                            showingReview = true
                        } label: {
                            Label(inboxCount > 0 ? "리뷰 (\(inboxCount))" : "리뷰", systemImage: "tray.full")
                        }
                        Button {
                            showingCompleted = true
                        } label: {
                            Label("완료 보관함", systemImage: "checkmark.circle")
                        }
                        Button {
                            showingStats = true
                        } label: {
                            Label("통계", systemImage: "chart.bar.xaxis")
                        }
                        Button {
                            showingSettings = true
                        } label: {
                            Label("설정", systemImage: "gearshape")
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal")
                    }
                    .accessibilityLabel("메뉴")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        addQuadrant = .q2
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("할 일 추가")
                }
            }
            .sheet(isPresented: $showingAdd) {
                TodoEditorSheet(initialQuadrant: addQuadrant)
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showingCompleted) {
                CompletedView()
            }
            .sheet(isPresented: $showingReview) {
                ReviewView()
            }
            .sheet(isPresented: $showingStats) {
                NavigationStack { StatsView() }
            }
            .sheet(isPresented: $showingOnboarding) {
                OnboardingView()
            }
            .sheet(isPresented: $showingFocus) {
                FocusView()
            }
            .sheet(item: $editingFromSearch) {
                TodoEditorSheet(existing: $0)
            }
            .onOpenURL { url in
                guard let link = DeepLink(url: url) else { return }
                handleDeepLink(link)
            }
            .onChange(of: navigator.pendingLink) { _, _ in
                // OpenIntent가 앱 실행 중에 남긴 이동 요청 처리.
                if let link = navigator.consume() { handleDeepLink(link) }
            }
            .onAppear {
                runAutoPromote()
                runAutoArchive()
                refreshNotifications()
                // 콜드 런치 시 인텐트가 남긴 이동 요청이 있으면 먼저 처리(.onChange는 초기값엔 발화 안 함).
                let pending = navigator.consume()
                if let pending { handleDeepLink(pending) }
                if !onboardingDone && pending == nil { showingOnboarding = true }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    runAutoPromote()
                    runAutoArchive()
                    refreshNotifications()
                }
            }
            .onChange(of: morningSummaryEnabled) { _, _ in refreshNotifications() }
            .onChange(of: morningSummaryHour) { _, _ in refreshNotifications() }
            .onChange(of: weeklyReviewEnabled) { _, _ in refreshNotifications() }
        }
    }

    /// 마감 임박 Q2 항목을 Q1으로 자동 승격(설정 ON일 때). 승격되면 안내 토스트.
    /// 딥링크·OpenIntent 공통 화면 이동 처리.
    private func handleDeepLink(_ link: DeepLink) {
        switch link {
        case .quadrant(let q):
            path = [q]
        case .item(let id):
            if let item = store.todo(id: id) {
                path = [item.quadrant]
            }
        case .inbox, .review:
            showingReview = true
        case .today:
            showingFocus = true
        }
    }

    private func runAutoPromote() {
        guard autoPromoteEnabled else { return }
        let n = (try? store.autoPromoteDueSoon(withinDays: Tuning.promoteWithinDays)) ?? 0
        if n > 0 {
            store.infoMessage = "마감 임박 \(n)개를 ‘즉시 실행’으로 옮겼어요"
        }
    }

    /// 오래된 Q4 항목을 완료 보관함으로 자동 정리(설정 ON일 때).
    private func runAutoArchive() {
        guard autoArchiveEnabled else { return }
        let n = (try? store.autoArchiveStaleQ4(olderThanDays: Tuning.staleQ4Days)) ?? 0
        if n > 0 {
            store.infoMessage = "오래된 ‘제거’ \(n)개를 보관함으로 정리했어요"
        }
    }

    /// 아침 요약·주간 리뷰 알림을 현재 설정/현황으로 다시 예약(또는 해제)한다.
    private func refreshNotifications() {
        if morningSummaryEnabled {
            let q1 = todos.filter { $0.quadrant == .q1 && !$0.isDone }.count
            let overdue = todos.filter { $0.isOverdue() }.count
            let inbox = inboxCount
            var parts: [String] = []
            if q1 > 0 { parts.append("즉시 실행 \(q1)") }
            if overdue > 0 { parts.append("지난 일 \(overdue)") }
            if inbox > 0 { parts.append("인박스 \(inbox)") }
            let body = parts.isEmpty
                ? "오늘 할 일을 매트릭스에서 점검해보세요."
                : parts.joined(separator: " · ") + " — 점검해보세요."
            NotificationScheduler.scheduleDailySummary(hour: morningSummaryHour, body: body)
        } else {
            NotificationScheduler.cancelDailySummary()
        }

        if weeklyReviewEnabled {
            NotificationScheduler.scheduleWeeklyReview()
        } else {
            NotificationScheduler.cancelWeeklyReview()
        }
    }

    /// 영구 저장소 로드 실패 → 인메모리 폴백 중임을 알리는 경고 배너.
    private var fallbackBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text("저장소를 불러오지 못해 임시 모드로 실행 중이에요. 변경사항이 저장되지 않을 수 있으니 앱을 재시작해보세요.")
                .font(.caption)
                .foregroundStyle(ClaudePalette.ink(scheme))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(Color.orange.opacity(scheme == .dark ? 0.18 : 0.10)))
        .padding(.horizontal, 8)
    }

    private func openDetail(_ q: Quadrant) { path = [q] }
    private func quickAdd(_ q: Quadrant) {
        addQuadrant = q
        showingAdd = true
    }

    /// 인박스(분류 대기) 배너 — 탭하면 리뷰 화면을 연다.
    private var inboxBanner: some View {
        Button {
            showingReview = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "tray.full")
                    .foregroundStyle(ClaudePalette.accent)
                Text("분류할 항목 \(inboxCount)개")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ClaudePalette.ink(scheme))
                Spacer(minLength: 0)
                Text("리뷰")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ClaudePalette.accent)
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(ClaudePalette.secondaryInk(scheme))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(ClaudePalette.accent.opacity(scheme == .dark ? 0.16 : 0.08)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(ClaudePalette.accent.opacity(0.30), lineWidth: 1))
            .padding(.horizontal, 8)
        }
        .buttonStyle(.plain)
    }

    /// Q1 과부하 경고 배너 — '불끄기'에만 매달리지 말고 Q2(계획)에 투자하라는 아이젠하워식 코칭.
    private var q1OverloadBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "flame.fill")
                .foregroundStyle(Quadrant.q1.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text("‘즉시 실행’이 \(items(in: .q1).count)개")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ClaudePalette.ink(scheme))
                Text("급한 불 끄기에 갇혀있진 않나요? ‘계획(중요)’에 시간을 확보해보세요.")
                    .font(.caption2)
                    .foregroundStyle(ClaudePalette.secondaryInk(scheme))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Quadrant.q1.tint.opacity(scheme == .dark ? 0.16 : 0.08)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(Quadrant.q1.tint.opacity(0.30), lineWidth: 1))
        .padding(.horizontal, 8)
    }

    private var matrixGrid: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                QuadrantCardView(quadrant: .q1, items: items(in: .q1), onOpen: openDetail, onAdd: quickAdd)
                QuadrantCardView(quadrant: .q2, items: items(in: .q2), onOpen: openDetail, onAdd: quickAdd)
            }
            .frame(maxHeight: .infinity)

            HStack(spacing: 10) {
                QuadrantCardView(quadrant: .q3, items: items(in: .q3), onOpen: openDetail, onAdd: quickAdd)
                QuadrantCardView(quadrant: .q4, items: items(in: .q4), onOpen: openDetail, onAdd: quickAdd)
            }
            .frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var searchResultsList: some View {
        List {
            ForEach(searchResults) { item in
                TodoListRow(item: item, showsQuadrant: true) { editingFromSearch = $0 }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private var tagFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(allTags, id: \.self) { tag in
                    let selected = selectedTag == tag
                    Button {
                        selectedTag = selected ? nil : tag
                    } label: {
                        Text("#\(tag)")
                            .font(.caption)
                            .foregroundStyle(selected ? Color.white : ClaudePalette.ink(scheme))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(
                                Capsule().fill(selected ? ClaudePalette.accent : ClaudePalette.surface(scheme)))
                            .overlay(
                                Capsule().strokeBorder(ClaudePalette.hairline(scheme),
                                                       lineWidth: selected ? 0 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
        }
    }
}
