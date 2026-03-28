//
//  TheoryRepository.swift
//  Freestand
//

import Foundation
import SwiftData

enum TheoryRepository {
    static func allSorted(context: ModelContext) throws -> [TheoryEntry] {
        let list = try context.fetch(FetchDescriptor<TheoryEntry>())
        return list.sorted { a, b in
            let ia = TheoryCategory.sortIndex(a.category)
            let ib = TheoryCategory.sortIndex(b.category)
            if ia != ib { return ia < ib }
            if a.sortOrder != b.sortOrder { return a.sortOrder > b.sortOrder }
            if a.updatedAt != b.updatedAt { return a.updatedAt > b.updatedAt }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
    }

    static func newId() -> String { UUID().uuidString }

    static func saveNew(
        context: ModelContext,
        name: String,
        short: String,
        detailed: String,
        workout: String,
        notes: String,
        category: String = TheoryCategory.other
    ) throws -> String {
        let id = newId()
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        let cat = TheoryCategory.normalize(category)
        let t = TheoryEntry(
            id: id,
            name: name,
            shortDescription: short,
            detailedDescription: detailed,
            workoutDetails: workout,
            notes: notes,
            updatedAt: now,
            sortOrder: 0,
            category: cat
        )
        context.insert(t)
        let v = TheoryVersionEntry(
            stableKey: ExportPayloadMapper.versionStableKey(theoryId: id, versionTimestamp: now, rowId: nil),
            theoryId: id,
            versionTimestamp: now,
            name: name,
            shortDescription: short,
            detailedDescription: detailed,
            workoutDetails: workout,
            notes: notes,
            category: cat
        )
        context.insert(v)
        try context.save()
        return id
    }

    static func update(context: ModelContext, theory: TheoryEntry) throws {
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        theory.updatedAt = now
        let v = TheoryVersionEntry(
            stableKey: ExportPayloadMapper.versionStableKey(theoryId: theory.id, versionTimestamp: now, rowId: nil),
            theoryId: theory.id,
            versionTimestamp: now,
            name: theory.name,
            shortDescription: theory.shortDescription,
            detailedDescription: theory.detailedDescription,
            workoutDetails: theory.workoutDetails,
            notes: theory.notes,
            category: theory.category
        )
        context.insert(v)
        try context.save()
    }

    static func delete(context: ModelContext, theory: TheoryEntry) throws {
        let tid = theory.id
        let vers = try context.fetch(FetchDescriptor<TheoryVersionEntry>())
        vers.filter { $0.theoryId == tid }.forEach { context.delete($0) }
        context.delete(theory)
        try context.save()
    }

    static func versions(context: ModelContext, theoryId: String) throws -> [TheoryVersionEntry] {
        try context.fetch(FetchDescriptor<TheoryVersionEntry>())
            .filter { $0.theoryId == theoryId }
            .sorted { $0.versionTimestamp > $1.versionTimestamp }
    }
}
