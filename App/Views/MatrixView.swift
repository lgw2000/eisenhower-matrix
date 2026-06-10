import SwiftUI
import SwiftData
import MatrixCore

struct MatrixView: View {
    @Query(sort: \TodoItem.createdAt) private var todos: [TodoItem]
    @State private var selectedTag: String?
    @State private var showingAdd = false
    @State private var showingSettings = false

    private var filtered: [TodoItem] {
        guard let tag = selectedTag else { return todos }
        return todos.filter { $0.tags.contains(tag) }
    }

    private var allTags: [String] {
        Array(Set(todos.flatMap(\.tags))).sorted()
    }

    private func items(in quadrant: Quadrant) -> [TodoItem] {
        TodoSorting.displayOrder(filtered.filter { $0.quadrant == quadrant && !$0.isDone })
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                if !allTags.isEmpty {
                    tagFilterBar
                }
                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow {
                        QuadrantCardView(quadrant: .q1, items: items(in: .q1))
                        QuadrantCardView(quadrant: .q2, items: items(in: .q2))
                    }
                    GridRow {
                        QuadrantCardView(quadrant: .q3, items: items(in: .q3))
                        QuadrantCardView(quadrant: .q4, items: items(in: .q4))
                    }
                }
                .padding(.horizontal, 8)
            }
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
        }
    }

    private var tagFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(allTags, id: \.self) { tag in
                    Button {
                        selectedTag = selectedTag == tag ? nil : tag
                    } label: {
                        Text("#\(tag)")
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(selectedTag == tag ? Color.accentColor.opacity(0.25) : Color(.systemGray5)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
        }
    }
}
