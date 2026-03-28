//
//  ExportImportService.swift
//  Freestand
//

import Foundation
import SwiftData

enum ExportImportService {
    static func exportJSON(context: ModelContext) throws -> String {
        let exercises = try context.fetch(FetchDescriptor<ExerciseLog>())
        let cardio = try context.fetch(FetchDescriptor<CardioLog>())
        let stretches = try context.fetch(FetchDescriptor<StretchLog>())
        let cold = try context.fetch(FetchDescriptor<ColdBathLog>())
        let theories = try context.fetch(FetchDescriptor<TheoryEntry>())
        let versions = try context.fetch(FetchDescriptor<TheoryVersionEntry>())

        let payload = FreeStandExport(
            schemaVersion: 1,
            exportedAt: Int64(Date().timeIntervalSince1970 * 1000),
            exercises: exercises.map { ExportPayloadMapper.exerciseToDTO($0) },
            cardio: cardio.map { ExportPayloadMapper.cardioToDTO($0) },
            stretchSessions: stretches.map { ExportPayloadMapper.stretchToDTO($0) },
            coldBathSessions: cold.map { ExportPayloadMapper.coldToDTO($0) },
            theories: theories.map { ExportPayloadMapper.theoryToDTO($0) },
            theoryVersions: versions.map { ExportPayloadMapper.versionToDTO($0) }
        )

        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try enc.encode(payload)
        return String(data: data, encoding: .utf8) ?? ""
    }

    static func importReplaceAll(context: ModelContext, json: String) throws {
        let data = json.data(using: .utf8) ?? Data()
        let parsed = try JSONDecoder().decode(FreeStandExport.self, from: data)
        guard parsed.schemaVersion == 1 else {
            throw NSError(domain: "Freestand", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unsupported schema version \(parsed.schemaVersion)"])
        }

        try deleteAllExerciseLogs(context)
        try deleteAllCardioLogs(context)
        try deleteAllStretchLogs(context)
        try deleteAllColdBathLogs(context)
        try deleteAllTheoryVersions(context)
        try deleteAllTheories(context)

        for d in parsed.exercises {
            context.insert(ExportPayloadMapper.exerciseFromDTO(d))
        }
        for d in parsed.cardio {
            context.insert(ExportPayloadMapper.cardioFromDTO(d))
        }
        for d in parsed.stretchSessions {
            context.insert(ExportPayloadMapper.stretchFromDTO(d))
        }
        for d in parsed.coldBathSessions {
            context.insert(ExportPayloadMapper.coldFromDTO(d))
        }
        for d in parsed.theories {
            context.insert(ExportPayloadMapper.theoryFromDTO(d))
        }
        for d in parsed.theoryVersions {
            context.insert(ExportPayloadMapper.versionFromDTO(d))
        }
        try context.save()
    }

    static func clearAllDatabaseTables(context: ModelContext) throws {
        try deleteAllExerciseLogs(context)
        try deleteAllCardioLogs(context)
        try deleteAllStretchLogs(context)
        try deleteAllColdBathLogs(context)
        try deleteAllTheoryVersions(context)
        try deleteAllTheories(context)
        try context.save()
    }

    static func deleteAllExerciseLogs(_ context: ModelContext) throws {
        try context.delete(model: ExerciseLog.self)
    }

    static func deleteAllCardioLogs(_ context: ModelContext) throws {
        try context.delete(model: CardioLog.self)
    }

    static func deleteAllStretchLogs(_ context: ModelContext) throws {
        try context.delete(model: StretchLog.self)
    }

    static func deleteAllColdBathLogs(_ context: ModelContext) throws {
        try context.delete(model: ColdBathLog.self)
    }

    static func deleteAllTheories(_ context: ModelContext) throws {
        try context.delete(model: TheoryEntry.self)
    }

    static func deleteAllTheoryVersions(_ context: ModelContext) throws {
        try context.delete(model: TheoryVersionEntry.self)
    }

    static func deleteDemoSeed(context: ModelContext) throws {
        let ex = try context.fetch(FetchDescriptor<ExerciseLog>())
        ex.filter { $0.id.hasPrefix(DemoDataSeed.idPrefix) }.forEach { context.delete($0) }
        let c = try context.fetch(FetchDescriptor<CardioLog>())
        c.filter { $0.id.hasPrefix(DemoDataSeed.idPrefix) }.forEach { context.delete($0) }
        let s = try context.fetch(FetchDescriptor<StretchLog>())
        s.filter { $0.id.hasPrefix(DemoDataSeed.idPrefix) }.forEach { context.delete($0) }
        let b = try context.fetch(FetchDescriptor<ColdBathLog>())
        b.filter { $0.id.hasPrefix(DemoDataSeed.idPrefix) }.forEach { context.delete($0) }
        try context.save()
    }
}
