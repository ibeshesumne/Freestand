//
//  UtilityScreens.swift
//  Freestand
//

import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    var body: some View {
        VStack(spacing: 16) {
            Text("Free Stand")
                .font(.largeTitle.weight(.semibold))
            Text("v7.0")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text("Training log, theories, and statistics.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Home")
    }
}

struct SearchExercisesView: View {
    @Query private var exercises: [ExerciseLog]
    @State private var filter = ""

    private var filtered: [ExerciseLog] {
        let needle = filter.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let base =
            needle.isEmpty
            ? exercises
            : exercises.filter { ($0.exercisename ?? "").lowercased().contains(needle) }
        return base.sorted { ($0.originalTimestamp ?? 0) > ($1.originalTimestamp ?? 0) }
    }

    var body: some View {
        List {
            ForEach(filtered, id: \.id) { e in
                NavigationLink {
                    ExerciseEditView(exerciseId: e.id)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(e.exercisename ?? "—")
                        Text(
                            "\(FreestandFormatting.formatListDateMillis(FreestandFormatting.displayTimestampExercise(e))) · \(FreestandFormatting.displayLoad(kg: e.loadKg, unit: e.unit))"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Search exercises")
        .searchable(text: $filter, prompt: "Filter by name")
    }
}

struct MergeExerciseNamesView: View {
    @Environment(\.modelContext) private var context
    @State private var names: [String] = []
    @State private var source = ""
    @State private var target = ""
    @State private var message: String?

    var body: some View {
        Form {
            Section("Rename every logged row from the source spelling to the target spelling.") {
                Picker("Source name", selection: $source) {
                    Text("—").tag("")
                    ForEach(names, id: \.self) { n in
                        Text(n).tag(n)
                    }
                }
                Picker("Target name", selection: $target) {
                    Text("—").tag("")
                    ForEach(names, id: \.self) { n in
                        Text(n).tag(n)
                    }
                }
                Button("Merge") {
                    let n = (try? ExerciseLogRepository.mergeExerciseName(from: source, to: target, context: context)) ?? 0
                    message = n > 0 ? "Updated \(n) row(s)." : "No rows updated."
                    refresh()
                }
                .disabled(source.isEmpty || target.isEmpty || source == target)
            }
            if let message {
                Section { Text(message).font(.caption) }
            }
        }
        .navigationTitle("Merge exercise names")
        .onAppear { refresh() }
    }

    private func refresh() {
        names = (try? ExerciseLogRepository.allDistinctExerciseNamesForMerge(context: context)) ?? []
    }
}

struct CardioTypesEditorView: View {
    @State private var custom: [String] = []
    @State private var picker: [String] = []

    var body: some View {
        List {
            Section("Admin custom types") {
                ForEach(custom, id: \.self) { t in
                    Text(t)
                }
                .onDelete { indexSet in
                    for i in indexSet {
                        FreestandPreferences.deleteCardioCustom(custom[i])
                    }
                    reload()
                }
            }
            Section("Types added from log screen") {
                ForEach(picker, id: \.self) { t in
                    Text(t)
                }
                .onDelete { indexSet in
                    for i in indexSet {
                        FreestandPreferences.deleteCardioPickerExtra(picker[i])
                    }
                    reload()
                }
            }
        }
        .navigationTitle("Cardio types")
        .onAppear { reload() }
    }

    private func reload() {
        custom = FreestandPreferences.cardioCustomTypes()
        picker = FreestandPreferences.cardioPickerExtras()
    }
}

struct StretchTypesEditorView: View {
    private let catalog = StretchTypesCatalog.shared
    @State private var custom: [String] = []
    @State private var picker: [String] = []

    var body: some View {
        List {
            Section("Bundled types are fixed; edit custom lists below.") {
                Text("Built-in: \(FreestandPreferences.builtInStretchTypesOrdered(catalog: catalog).joined(separator: ", "))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Admin custom types") {
                ForEach(custom, id: \.self) { t in
                    Text(t)
                }
                .onDelete { indexSet in
                    for i in indexSet {
                        FreestandPreferences.deleteStretchCustom(custom[i])
                    }
                    reload()
                }
            }
            Section("Types added from log screen") {
                ForEach(picker, id: \.self) { t in
                    Text(t)
                }
                .onDelete { indexSet in
                    for i in indexSet {
                        FreestandPreferences.deleteStretchPickerExtra(picker[i])
                    }
                    reload()
                }
            }
        }
        .navigationTitle("Stretch types")
        .onAppear { reload() }
    }

    private func reload() {
        custom = FreestandPreferences.stretchCustomTypes()
        picker = FreestandPreferences.stretchPickerExtras()
    }
}

struct AdminView: View {
    @Environment(\.modelContext) private var context

    @State private var documentForExport: JSONStringDocument?
    @State private var showExport = false
    @State private var showImporter = false
    @State private var alertMessage: String?
    @State private var showAlertTip = false
    @State private var pendingImportURL: URL?
    @State private var confirmImport = false

    var body: some View {
        List {
            Section("Backup") {
                Button("Export JSON…") {
                    documentForExport = JSONStringDocument(
                        text: (try? ExportImportService.exportJSON(context: context)) ?? ""
                    )
                    showExport = true
                }
                Button("Import JSON…") { showImporter = true }
            }
            Section("Delete by category") {
                adminDeleteButton("Delete all exercises") {
                    try ExportImportService.deleteAllExerciseLogs(context)
                    try context.save()
                }
                adminDeleteButton("Delete all cardio") {
                    try ExportImportService.deleteAllCardioLogs(context)
                    try context.save()
                }
                adminDeleteButton("Delete all stretch sessions") {
                    try ExportImportService.deleteAllStretchLogs(context)
                    try context.save()
                }
                adminDeleteButton("Delete all cold baths") {
                    try ExportImportService.deleteAllColdBathLogs(context)
                    try context.save()
                }
                adminDeleteButton("Delete all theories") {
                    try ExportImportService.deleteAllTheoryVersions(context)
                    try ExportImportService.deleteAllTheories(context)
                    try context.save()
                }
            }
            Section {
                Button("Clear all data", role: .destructive) {
                    do {
                        try ExportImportService.clearAllDatabaseTables(context: context)
                        FreestandPreferences.clearAll()
                        alertMessage = "All database tables cleared."
                        showAlertTip = true
                    } catch {
                        alertMessage = error.localizedDescription
                        showAlertTip = true
                    }
                }
            }
            Section("Theories") {
                Button("Restore starter theories") {
                    do {
                        try BundledTheoriesSeeder.seedIfMissing(context: context)
                        alertMessage = "Starter theories ensured (missing IDs only)."
                        showAlertTip = true
                    } catch {
                        alertMessage = error.localizedDescription
                        showAlertTip = true
                    }
                }
            }
            Section("Types & merge") {
                NavigationLink("Edit cardio types") { CardioTypesEditorView() }
                NavigationLink("Edit stretch types") { StretchTypesEditorView() }
                NavigationLink("Merge exercise names") { MergeExerciseNamesView() }
            }
            Section("Demo data") {
                Button("Load 30-day demo") {
                    do {
                        try DemoDataSeed.loadThirtyDayDemo(context: context)
                        alertMessage = "Demo data loaded."
                        showAlertTip = true
                    } catch {
                        alertMessage = error.localizedDescription
                        showAlertTip = true
                    }
                }
                Button("Remove demo data", role: .destructive) {
                    do {
                        try ExportImportService.deleteDemoSeed(context: context)
                        alertMessage = "Demo data removed."
                        showAlertTip = true
                    } catch {
                        alertMessage = error.localizedDescription
                        showAlertTip = true
                    }
                }
            }
        }
        .navigationTitle("Admin")
        .fileExporter(
            isPresented: $showExport,
            document: documentForExport,
            contentType: .json,
            defaultFilename: "freestand-backup"
        ) { _ in
            documentForExport = nil
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json, .data]) { result in
            switch result {
            case let .success(url):
                pendingImportURL = url
                confirmImport = true
            case let .failure(err):
                alertMessage = err.localizedDescription
                showAlertTip = true
            }
        }
        .alert("Import JSON?", isPresented: $confirmImport) {
            Button("Import", role: .destructive) {
                if let url = pendingImportURL {
                    let access = url.startAccessingSecurityScopedResource()
                    defer {
                        if access { url.stopAccessingSecurityScopedResource() }
                    }
                    do {
                        let data = try Data(contentsOf: url)
                        let text = String(data: data, encoding: .utf8) ?? ""
                        try ExportImportService.importReplaceAll(context: context, json: text)
                        alertMessage = "Import complete."
                        showAlertTip = true
                    } catch {
                        alertMessage = error.localizedDescription
                        showAlertTip = true
                    }
                }
                pendingImportURL = nil
            }
            Button("Cancel", role: .cancel) { pendingImportURL = nil }
        } message: {
            Text("This replaces all local Free Stand data with the file contents.")
        }
        .alert("Notice", isPresented: $showAlertTip) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private func adminDeleteButton(_ title: String, action: @escaping () throws -> Void) -> some View {
        Button(title, role: .destructive) {
            do {
                try action()
                alertMessage = "Done."
                showAlertTip = true
            } catch {
                alertMessage = error.localizedDescription
                showAlertTip = true
            }
        }
    }
}

struct JSONStringDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var text: String

    init(text: String) { self.text = text }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let s = String(data: data, encoding: .utf8)
        else {
            throw CocoaError(.fileReadCorruptFile)
        }
        text = s
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: text.data(using: .utf8) ?? Data())
    }
}
