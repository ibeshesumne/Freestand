//
//  BundledTheoriesSeeder.swift
//  Freestand
//

import Foundation
import SwiftData

private struct BundledTheoryRow: Codable {
    var id: String
    var name: String
    var shortDescription: String
    var detailedDescription: String
    var workoutDetails: String
    var notes: String = ""
    var sortOrder: Int = 0
    var category: String = TheoryCategory.other
}

enum BundledTheoriesSeeder {
    static func seedIfMissing(context: ModelContext, bundle: Bundle = .main) throws {
        guard let url = bundle.url(forResource: "bundled_theories", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let rows = try? JSONDecoder().decode([BundledTheoryRow].self, from: data)
        else { return }

        let now = Int64(Date().timeIntervalSince1970 * 1000)
        for r in rows {
            let cat = TheoryCategory.normalize(r.category)
            let theoryId = r.id
            var fd = FetchDescriptor<TheoryEntry>(predicate: #Predicate<TheoryEntry> { $0.id == theoryId })
            fd.fetchLimit = 1
            if try context.fetch(fd).first != nil { continue }

            let entry = TheoryEntry(
                id: r.id,
                name: r.name,
                shortDescription: r.shortDescription,
                detailedDescription: r.detailedDescription,
                workoutDetails: r.workoutDetails,
                notes: r.notes,
                updatedAt: now,
                sortOrder: r.sortOrder,
                category: cat
            )
            context.insert(entry)
            let ver = TheoryVersionEntry(
                stableKey: ExportPayloadMapper.versionStableKey(theoryId: r.id, versionTimestamp: now, rowId: nil),
                theoryId: r.id,
                versionTimestamp: now,
                name: r.name,
                shortDescription: r.shortDescription,
                detailedDescription: r.detailedDescription,
                workoutDetails: r.workoutDetails,
                notes: r.notes,
                category: cat
            )
            context.insert(ver)
        }
        try context.save()
    }
}
