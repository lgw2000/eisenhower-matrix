import SwiftUI
import SwiftData
import MatrixCore

struct MatrixView: View {
    @Environment(TodoStore.self) private var store
    @Query(sort: \TodoItem.createdAt) private var todos: [TodoItem]
    @State private var selectedTag: String?
    @State private var showingAdd = false
    @State private var showingSettings = false
    @State private var searchText = ""
    @State private var editingFromSearch: TodoItem?
    @State private var path: [Quadrant] = []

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
            item.tags.contains { $0.localizedCaseInsensitiveContains(query) }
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
                if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                    searchResultsList
                } else {
                    if !allTags.isEmpty {
                        tagFilterBar
                    }
                    matrixGrid
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(AmbientBackground())
            .searchable(text: $searchText, prompt: "제목·메모·태그 검색")
            .navigationTitle("아이젠하워 매트릭스")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Quadrant.self) { quadrant in
                QuadrantDetailView(quadrant: quadrant)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAdd) {
                TodoEditorSheet()
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(item: $editingFromSearch) {
                TodoEditorSheet(existing: $0)
            }
            .onOpenURL { url in
                guard let link = DeepLink(url: url) else { return }
                switch link {
                case .quadrant(let q):
                    path = [q]
                case .item(let id):
                    if let item = store.todo(id: id) {
                        path = [item.quadrant]
                    }
                case .inbox, .review:
                    break  // 2·3단계에서 처리
                }
            }
        }
    }

    private var matrixGrid: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                QuadrantCardView(quadrant: .q1, items: items(in: .q1)) { path = [$0] }
                QuadrantCardView(quadrant: .q2, items: items(in: .q2)) { path = [$0] }
            }
            .frame(maxHeight: .infinity)

            HStack(spacing: 10) {
                QuadrantCardView(quadrant: .q3, items: items(in: .q3)) { path = [$0] }
                QuadrantCardView(quadrant: .q4, items: items(in: .q4)) { path = [$0] }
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
                    Button {
                        selectedTag = selectedTag == tag ? nil : tag
                    } label: {
                        ZStack {
                            if selectedTag == tag {
                                Capsule()
                                    .fill(Color.accentColor.opacity(0.85))
                                    .blur(radius: 4)
                                    .padding(2)
                            }
                            Text("#\(tag)")
                                .font(.caption)
                                .foregroundStyle(selectedTag == tag ? .white : .primary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .glassEffect(.clear.interactive(), in: .capsule)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
        }
    }
}
