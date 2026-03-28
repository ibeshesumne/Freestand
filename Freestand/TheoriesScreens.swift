//
//  TheoriesScreens.swift
//  Freestand
//

import SwiftData
import SwiftUI

struct TheoriesOverviewView: View {
    var body: some View {
        List(TheoryCategory.orderedKeys, id: \.self) { key in
            NavigationLink {
                TheoryCategoryListView(categoryKey: key)
            } label: {
                Text(TheoryCategory.label(key))
            }
        }
        .navigationTitle("Theories")
    }
}

struct TheoryCategoryListView: View {
    let categoryKey: String
    @Query private var allTheories: [TheoryEntry]

    private var theories: [TheoryEntry] {
        allTheories
            .filter { TheoryCategory.normalize($0.category) == TheoryCategory.normalize(categoryKey) }
            .sorted { a, b in
                if a.sortOrder != b.sortOrder { return a.sortOrder > b.sortOrder }
                if a.updatedAt != b.updatedAt { return a.updatedAt > b.updatedAt }
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
    }

    var body: some View {
        List(theories, id: \.id) { t in
            NavigationLink {
                TheoryDetailView(theoryId: t.id)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t.name)
                    Text(t.shortDescription).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
            }
        }
        .navigationTitle(TheoryCategory.label(categoryKey))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    TheoryInputView(theoryId: nil, initialCategory: categoryKey)
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }
}

struct TheoryDetailView: View {
    let theoryId: String
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var all: [TheoryEntry]

    private var theory: TheoryEntry? {
        all.first { $0.id == theoryId }
    }

    var body: some View {
        Group {
            if let t = theory {
                List {
                    Section("Summary") { Text(t.shortDescription) }
                    Section("Details") { Text(t.detailedDescription) }
                    Section("Workout") { Text(t.workoutDetails) }
                    if !t.notes.isEmpty {
                        Section("Notes") { Text(t.notes) }
                    }
                    Section {
                        NavigationLink("Edit") {
                            TheoryInputView(theoryId: t.id)
                        }
                        Button("Delete", role: .destructive) {
                            try? TheoryRepository.delete(context: context, theory: t)
                            dismiss()
                        }
                    }
                }
                .navigationTitle(t.name)
                .navigationBarTitleDisplayMode(.inline)
            } else {
                ContentUnavailableView(
                    "Not found",
                    systemImage: "book.closed",
                    description: Text("This theory may have been deleted.")
                )
            }
        }
    }
}

struct TheoryInputView: View {
    let theoryId: String?
    var initialCategory: String = TheoryCategory.other

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var shortDescription = ""
    @State private var detailedDescription = ""
    @State private var workoutDetails = ""
    @State private var notes = ""
    @State private var category = TheoryCategory.other

    var body: some View {
        Form {
            Section("Basics") {
                TextField("Name", text: $name)
                Picker("Category", selection: $category) {
                    ForEach(TheoryCategory.orderedKeys, id: \.self) { k in
                        Text(TheoryCategory.label(k)).tag(k)
                    }
                }
            }
            Section("Short summary") {
                TextField("One or two lines", text: $shortDescription, axis: .vertical).lineLimit(3 ... 6)
            }
            Section("Detailed description") {
                TextField("Details", text: $detailedDescription, axis: .vertical).lineLimit(5 ... 12)
            }
            Section("Workout details") {
                TextField("How it applies", text: $workoutDetails, axis: .vertical).lineLimit(5 ... 12)
            }
            Section("Notes") {
                TextField("Optional", text: $notes, axis: .vertical).lineLimit(3 ... 8)
            }
        }
        .navigationTitle(theoryId == nil ? "New theory" : "Edit theory")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
            }
        }
        .onAppear {
            category = TheoryCategory.normalize(initialCategory)
            loadExisting()
        }
    }

    private func loadExisting() {
        guard let theoryId else { return }
        var fd = FetchDescriptor<TheoryEntry>(predicate: #Predicate<TheoryEntry> { $0.id == theoryId })
        fd.fetchLimit = 1
        guard let t = try? context.fetch(fd).first else { return }
        name = t.name
        shortDescription = t.shortDescription
        detailedDescription = t.detailedDescription
        workoutDetails = t.workoutDetails
        notes = t.notes
        category = TheoryCategory.normalize(t.category)
    }

    private func save() {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return }
        do {
            if let theoryId {
                var fd = FetchDescriptor<TheoryEntry>(predicate: #Predicate<TheoryEntry> { $0.id == theoryId })
                fd.fetchLimit = 1
                if let t = try context.fetch(fd).first {
                    t.name = n
                    t.shortDescription = shortDescription
                    t.detailedDescription = detailedDescription
                    t.workoutDetails = workoutDetails
                    t.notes = notes
                    t.category = TheoryCategory.normalize(category)
                    try TheoryRepository.update(context: context, theory: t)
                }
            } else {
                _ = try TheoryRepository.saveNew(
                    context: context,
                    name: n,
                    short: shortDescription,
                    detailed: detailedDescription,
                    workout: workoutDetails,
                    notes: notes,
                    category: category
                )
            }
            dismiss()
        } catch {}
    }
}
