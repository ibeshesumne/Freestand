//
//  EditForms.swift
//  Freestand
//

import SwiftData
import SwiftUI

struct ExerciseEditView: View {
    let exerciseId: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var setStr = ""
    @State private var repStr = ""
    @State private var loadStr = ""
    @State private var comments = ""
    @State private var unit = "kg"
    @State private var duplicateCanonical: String?
    @State private var duplicateRawName = ""
    @State private var showDuplicate = false
    @State private var fuzzyMatch: String?
    @State private var fuzzyRawName = ""
    @State private var showFuzzy = false

    var body: some View {
        Form {
            Section("Exercise") {
                TextField("Name", text: $name)
                    .autocorrectionDisabled()
                Picker("Unit", selection: $unit) {
                    Text("kg").tag("kg")
                    Text("lbs").tag("lbs")
                }
                TextField("Sets", text: $setStr).keyboardType(.numberPad)
                TextField("Reps", text: $repStr).keyboardType(.numberPad)
                TextField("Load", text: $loadStr).keyboardType(.decimalPad)
                TextField("Comments", text: $comments, axis: .vertical).lineLimit(3 ... 6)
            }
            if exerciseId != nil {
                Section {
                    Button("Delete", role: .destructive) { deleteExercise() }
                }
            }
        }
        .navigationTitle(exerciseId == nil ? "Exercise" : "Edit exercise")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { attemptSave() }
            }
        }
        .onAppear {
            loadExisting()
        }
        .alert("Matching name", isPresented: $showDuplicate) {
            if let c = duplicateCanonical {
                Button("Use “\(c)”") {
                    name = c
                    persistExercise(finalName: c)
                    duplicateCanonical = nil
                }
            }
            Button("Keep typed") {
                persistExercise(finalName: duplicateRawName)
                duplicateCanonical = nil
            }
            Button("Cancel", role: .cancel) {
                duplicateCanonical = nil
            }
        } message: {
            if let c = duplicateCanonical {
                Text("Another entry uses a matching name. Use canonical spelling “\(c)”?")
            }
        }
        .alert("Did you mean…", isPresented: $showFuzzy) {
            if let f = fuzzyMatch {
                Button("Use “\(f)”") {
                    name = f
                    persistExercise(finalName: f)
                    fuzzyMatch = nil
                }
            }
            Button("Keep typed") {
                persistExercise(finalName: fuzzyRawName)
                fuzzyMatch = nil
            }
            Button("Cancel", role: .cancel) {
                fuzzyMatch = nil
            }
        } message: {
            if let f = fuzzyMatch {
                Text("Similar name found: “\(f)”")
            }
        }
    }

    private func loadExisting() {
        guard let exerciseId else { return }
        var d = FetchDescriptor<ExerciseLog>(predicate: #Predicate<ExerciseLog> { $0.id == exerciseId })
        d.fetchLimit = 1
        guard let e = try? context.fetch(d).first else { return }
        name = e.exercisename ?? ""
        setStr = e.setCount.map(String.init) ?? ""
        repStr = e.rep.map(String.init) ?? ""
        let u = e.unit.isEmpty ? "kg" : e.unit
        unit = u
        let display = FreestandFormatting.kgToInputValue(kg: e.loadKg, unit: u)
        loadStr = display == 0 ? "" : String(format: "%.2f", display)
        comments = e.comments ?? ""
    }

    private func attemptSave() {
        let rawName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if rawName.isEmpty { return }

        Task { @MainActor in
            if let canon = try? ExerciseLogRepository.canonicalExerciseNameIfDuplicate(name: rawName, excludeId: exerciseId, context: context),
               canon != rawName {
                duplicateRawName = rawName
                duplicateCanonical = canon
                showDuplicate = true
                return
            }
            if let fuzzy = try? ExerciseLogRepository.fuzzySuggestionForExerciseName(name: rawName, context: context),
               fuzzy != rawName {
                fuzzyRawName = rawName
                fuzzyMatch = fuzzy
                showFuzzy = true
                return
            }
            persistExercise(finalName: rawName)
        }
    }

    private func persistExercise(finalName: String) {
        let loadVal = Double(loadStr.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let kg = FreestandFormatting.inputLoadToKg(value: loadVal, unit: unit)
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        do {
            var existing: ExerciseLog?
            if let exerciseId {
                var fd = FetchDescriptor<ExerciseLog>(predicate: #Predicate<ExerciseLog> { $0.id == exerciseId })
                fd.fetchLimit = 1
                existing = try context.fetch(fd).first
            }
            let eid = exerciseId ?? ExerciseLogRepository.newId()
            let setVal = Int(setStr.trimmingCharacters(in: .whitespacesAndNewlines))
            let repVal = Int(repStr.trimmingCharacters(in: .whitespacesAndNewlines))
            if let ex = existing {
                ex.setCount = setVal
                ex.rep = repVal
                ex.loadKg = kg
                ex.exercisename = finalName.trimmingCharacters(in: .whitespacesAndNewlines)
                ex.unit = unit
                ex.comments = comments.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
                ex.modifiedTimestamp = now
            } else {
                let entity = ExerciseLog(
                    id: eid,
                    setCount: setVal,
                    rep: repVal,
                    loadKg: kg,
                    exercisename: finalName.trimmingCharacters(in: .whitespacesAndNewlines),
                    unit: unit,
                    comments: comments.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
                    originalTimestamp: now,
                    modifiedTimestamp: now
                )
                context.insert(entity)
            }
            try context.save()
            dismiss()
        } catch {}
    }

    private func deleteExercise() {
        guard let exerciseId else { return }
        var fd = FetchDescriptor<ExerciseLog>(predicate: #Predicate<ExerciseLog> { $0.id == exerciseId })
        fd.fetchLimit = 1
        if let e = try? context.fetch(fd).first {
            context.delete(e)
            try? context.save()
        }
        dismiss()
    }
}

private extension String {
    var nilIfEmpty: String? {
        let t = trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}

struct CardioEditView: View {
    let cardioId: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var types: [String] = []
    @State private var selectedType = ""
    @State private var name = ""
    @State private var durationStr = ""
    @State private var intensity = ""
    @State private var comments = ""
    @State private var showAddType = false
    @State private var newTypeName = ""

    var body: some View {
        Form {
            Section {
                Picker("Type", selection: $selectedType) {
                    ForEach(types, id: \.self) { t in
                        Text(t).tag(t)
                    }
                }
                Button("Add custom type…") { showAddType = true }
            }
            Section("Session") {
                TextField("Name (optional)", text: $name)
                TextField("Duration (seconds)", text: $durationStr).keyboardType(.numberPad)
                TextField("Intensity / plan", text: $intensity)
                TextField("Comments", text: $comments, axis: .vertical).lineLimit(3 ... 6)
            }
            if cardioId != nil {
                Section {
                    Button("Delete", role: .destructive) { deleteRow() }
                }
            }
        }
        .navigationTitle(cardioId == nil ? "Cardio" : "Edit cardio")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
            }
        }
        .onAppear {
            types = FreestandPreferences.allCardioTypes()
            if selectedType.isEmpty { selectedType = types.first ?? "Walk" }
            loadExisting()
            mergeTypesIfNeeded()
        }
        .sheet(isPresented: $showAddType) {
            NavigationStack {
                Form {
                    TextField("Type name", text: $newTypeName)
                }
                .navigationTitle("New cardio type")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            showAddType = false
                            newTypeName = ""
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            let n = newTypeName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !n.isEmpty else { return }
                            FreestandPreferences.saveCardioPickerExtra(n)
                            types = FreestandPreferences.allCardioTypes()
                            selectedType = n
                            newTypeName = ""
                            showAddType = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private func mergeTypesIfNeeded() {
        guard let cardioId else { return }
        var fd = FetchDescriptor<CardioLog>(predicate: #Predicate<CardioLog> { $0.id == cardioId })
        fd.fetchLimit = 1
        guard let e = try? context.fetch(fd).first, let t = e.exerciseType?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return }
        if !types.contains(where: { $0.caseInsensitiveCompare(t) == .orderedSame }) {
            types = types + [t]
        }
        if types.contains(t) {
            selectedType = t
        } else if let m = types.first(where: { $0.caseInsensitiveCompare(t) == .orderedSame }) {
            selectedType = m
        }
    }

    private func loadExisting() {
        guard let cardioId else { return }
        var fd = FetchDescriptor<CardioLog>(predicate: #Predicate<CardioLog> { $0.id == cardioId })
        fd.fetchLimit = 1
        guard let e = try? context.fetch(fd).first else { return }
        if let t = e.exerciseType { selectedType = t }
        name = e.exercisename ?? ""
        durationStr = e.recordedDurationSeconds.map(String.init) ?? ""
        intensity = e.intensityPlanned ?? ""
        comments = e.comments ?? ""
    }

    private func save() {
        let dur = Int64(durationStr.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        var existing: CardioLog?
        if let cardioId {
            var fd = FetchDescriptor<CardioLog>(predicate: #Predicate<CardioLog> { $0.id == cardioId })
            fd.fetchLimit = 1
            existing = try? context.fetch(fd).first
        }
        let eid = cardioId ?? UUID().uuidString
        if let ex = existing {
            ex.exerciseType = selectedType
            ex.exercisename = name.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
            ex.intensityPlanned = intensity.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
            ex.recordedDurationSeconds = dur
            ex.modifiedTimestamp = now
            ex.comments = comments.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        } else {
            let row = CardioLog(
                id: eid,
                exerciseType: selectedType,
                exercisename: name.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
                setValue: nil,
                plannedDurationSeconds: nil,
                intensityPlanned: intensity.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
                recordedDurationSeconds: dur,
                exerciseDate: now,
                originalTimestamp: now,
                modifiedTimestamp: now,
                comments: comments.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
            )
            context.insert(row)
        }
        try? context.save()
        dismiss()
    }

    private func deleteRow() {
        guard let cardioId else { return }
        var fd = FetchDescriptor<CardioLog>(predicate: #Predicate<CardioLog> { $0.id == cardioId })
        fd.fetchLimit = 1
        if let e = try? context.fetch(fd).first {
            context.delete(e)
            try? context.save()
        }
        dismiss()
    }
}

struct ColdBathEditView: View {
    let sessionId: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var location = ""
    @State private var temp = ""
    @State private var durationStr = ""
    @State private var comments = ""

    var body: some View {
        Form {
            Section {
                TextField("Location", text: $location)
                TextField("Water temperature", text: $temp)
                TextField("Duration (seconds)", text: $durationStr).keyboardType(.numberPad)
                TextField("Comments", text: $comments, axis: .vertical).lineLimit(3 ... 6)
            }
            if sessionId != nil {
                Section {
                    Button("Delete", role: .destructive) { deleteRow() }
                }
            }
        }
        .navigationTitle(sessionId == nil ? "Cold bath" : "Edit cold bath")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
            }
        }
        .onAppear { loadExisting() }
    }

    private func loadExisting() {
        guard let sessionId else { return }
        var fd = FetchDescriptor<ColdBathLog>(predicate: #Predicate<ColdBathLog> { $0.id == sessionId })
        fd.fetchLimit = 1
        guard let e = try? context.fetch(fd).first else { return }
        location = e.location ?? ""
        temp = e.waterTemperature ?? ""
        durationStr = e.recordedDurationSeconds.map(String.init) ?? ""
        comments = e.comments ?? ""
    }

    private func save() {
        let dur = Int64(durationStr.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        var existing: ColdBathLog?
        if let sessionId {
            var fd = FetchDescriptor<ColdBathLog>(predicate: #Predicate<ColdBathLog> { $0.id == sessionId })
            fd.fetchLimit = 1
            existing = try? context.fetch(fd).first
        }
        let eid = sessionId ?? UUID().uuidString
        if let ex = existing {
            ex.location = location.nilIfEmpty
            ex.waterTemperature = temp.nilIfEmpty
            ex.recordedDurationSeconds = dur
            ex.modifiedTimestamp = now
            ex.comments = comments.nilIfEmpty
        } else {
            let row = ColdBathLog(
                id: eid,
                location: location.nilIfEmpty,
                waterTemperature: temp.nilIfEmpty,
                recordedDurationSeconds: dur,
                sessionDate: now,
                originalTimestamp: now,
                modifiedTimestamp: now,
                comments: comments.nilIfEmpty
            )
            context.insert(row)
        }
        try? context.save()
        dismiss()
    }

    private func deleteRow() {
        guard let sessionId else { return }
        var fd = FetchDescriptor<ColdBathLog>(predicate: #Predicate<ColdBathLog> { $0.id == sessionId })
        fd.fetchLimit = 1
        if let e = try? context.fetch(fd).first {
            context.delete(e)
            try? context.save()
        }
        dismiss()
    }
}

struct StretchEditView: View {
    let stretchId: String?
    /// When set (e.g. from stretch list by type), type is fixed for new sessions.
    var presetStretchTypeKey: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let catalog = StretchTypesCatalog.shared

    @State private var types: [String] = []
    @State private var selectedType = ""
    @State private var readonlyTypeLabel = ""
    @State private var name = ""
    @State private var durationStr = ""
    @State private var comments = ""
    @State private var showAddType = false
    @State private var newTypeName = ""
    @State private var newTypeAbout = ""

    private var isEditing: Bool { stretchId != nil }
    private var presetLocked: Bool { stretchId == nil && presetStretchTypeKey != nil }

    /// Type label that matches bundled `stretch_types.json` names (for description + examples).
    private var resolvedTypeKeyForCatalog: String? {
        if isEditing {
            let canon = StretchSessionTypeBucket.canonicalTypeOrOther(stretchType: readonlyTypeLabel, catalog: catalog)
            return canon == StretchSessionTypeBucket.other ? nil : canon
        }
        if presetLocked {
            return presetStretchTypeKey == StretchSessionTypeBucket.other ? nil : presetStretchTypeKey
        }
        return selectedType.isEmpty ? nil : selectedType
    }

    private var catalogEntryForSelection: StretchTypeEntry? {
        catalog.findByName(resolvedTypeKeyForCatalog)
    }

    private var exampleMovementsForSelection: [String] {
        catalog.exampleMovements(forTypeLabel: resolvedTypeKeyForCatalog)
    }

    var body: some View {
        Form {
            if isEditing {
                Section("Type") {
                    Text(readonlyTypeLabel.isEmpty ? "—" : readonlyTypeLabel).foregroundStyle(.secondary)
                }
            } else if presetLocked, let presetKey = presetStretchTypeKey {
                Section("Type") {
                    Text(StretchSessionTypeBucket.label(for: presetKey)).foregroundStyle(.secondary)
                }
            } else {
                Section {
                    Picker("Type", selection: $selectedType) {
                        ForEach(types, id: \.self) { t in
                            Text(t).tag(t)
                        }
                    }
                    Button("Add custom type…") { showAddType = true }
                }
            }

            if let entry = catalogEntryForSelection, !entry.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Section("About this type") {
                    Text(entry.description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let note = entry.sourceNote, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            if !exampleMovementsForSelection.isEmpty {
                Section("Example movements") {
                    ForEach(Array(exampleMovementsForSelection.enumerated()), id: \.offset) { _, ex in
                        Button(ex) { name = ex }
                    }
                }
            }

            Section("Session") {
                TextField("Name", text: $name)
                TextField("Duration (seconds)", text: $durationStr).keyboardType(.numberPad)
                TextField("Comments", text: $comments, axis: .vertical).lineLimit(3 ... 6)
            }
            if stretchId != nil {
                Section {
                    Button("Delete", role: .destructive) { deleteRow() }
                }
            }
        }
        .navigationTitle(isEditing ? "Edit stretch" : "Stretch")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
            }
        }
        .onAppear {
            types = FreestandPreferences.allStretchTypes(catalog: catalog)
            if selectedType.isEmpty { selectedType = types.first ?? "" }
            loadExisting()
            if presetLocked, let k = presetStretchTypeKey, k != StretchSessionTypeBucket.other {
                readonlyTypeLabel = k
            }
        }
        .sheet(isPresented: $showAddType) {
            NavigationStack {
                Form {
                    TextField("Type name", text: $newTypeName)
                    TextField("About (optional)", text: $newTypeAbout, axis: .vertical).lineLimit(3 ... 6)
                }
                .navigationTitle("New stretch type")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            showAddType = false
                            newTypeName = ""
                            newTypeAbout = ""
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            let n = newTypeName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !n.isEmpty else { return }
                            FreestandPreferences.saveStretchPickerExtra(n, aboutNote: newTypeAbout)
                            types = FreestandPreferences.allStretchTypes(catalog: catalog)
                            selectedType = n
                            newTypeName = ""
                            newTypeAbout = ""
                            showAddType = false
                        }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }

    private func loadExisting() {
        guard let stretchId else { return }
        var fd = FetchDescriptor<StretchLog>(predicate: #Predicate<StretchLog> { $0.id == stretchId })
        fd.fetchLimit = 1
        guard let e = try? context.fetch(fd).first else { return }
        readonlyTypeLabel = e.stretchType ?? ""
        name = e.stretchName ?? ""
        durationStr = e.recordedDurationSeconds.map(String.init) ?? ""
        comments = e.comments ?? ""
    }

    private func resolvedTypeForSave() -> String {
        if isEditing { return readonlyTypeLabel }
        if presetLocked {
            guard let k = presetStretchTypeKey else { return "" }
            return k == StretchSessionTypeBucket.other ? "" : k
        }
        return selectedType
    }

    private func save() {
        let dur = Int64(durationStr.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        var existing: StretchLog?
        if let stretchId {
            var fd = FetchDescriptor<StretchLog>(predicate: #Predicate<StretchLog> { $0.id == stretchId })
            fd.fetchLimit = 1
            existing = try? context.fetch(fd).first
        }
        let eid = stretchId ?? UUID().uuidString
        if let ex = existing {
            ex.stretchType = resolvedTypeForSave().nilIfEmpty
            ex.stretchName = name.nilIfEmpty
            ex.recordedDurationSeconds = dur
            ex.modifiedTimestamp = now
            ex.comments = comments.nilIfEmpty
        } else {
            let row = StretchLog(
                id: eid,
                stretchType: resolvedTypeForSave().nilIfEmpty,
                stretchName: name.nilIfEmpty,
                setValue: nil,
                plannedDurationSeconds: nil,
                recordedDurationSeconds: dur,
                sessionDate: now,
                originalTimestamp: now,
                modifiedTimestamp: now,
                comments: comments.nilIfEmpty
            )
            context.insert(row)
        }
        try? context.save()
        dismiss()
    }

    private func deleteRow() {
        guard let stretchId else { return }
        var fd = FetchDescriptor<StretchLog>(predicate: #Predicate<StretchLog> { $0.id == stretchId })
        fd.fetchLimit = 1
        if let e = try? context.fetch(fd).first {
            context.delete(e)
            try? context.save()
        }
        dismiss()
    }
}
