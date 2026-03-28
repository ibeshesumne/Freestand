//
//  ExportPayload.swift
//  Freestand
//
//  JSON schema matches Android `ExportImport.FreeStandExport` (Gson field names).
//

import Foundation

struct FreeStandExport: Codable {
    var schemaVersion: Int = 1
    var exportedAt: Int64
    var exercises: [ExerciseDTO] = []
    var cardio: [CardioDTO] = []
    var stretchSessions: [StretchDTO] = []
    var coldBathSessions: [ColdBathDTO] = []
    var theories: [TheoryDTO] = []
    var theoryVersions: [TheoryVersionDTO] = []
}

struct ExerciseDTO: Codable {
    var id: String
    var set: Int?
    var rep: Int?
    var load: Double?
    var exercisename: String?
    var unit: String
    var comments: String?
    var originalTimestamp: Int64?
    var modifiedTimestamp: Int64?
}

struct CardioDTO: Codable {
    var id: String
    var exerciseType: String?
    var exercisename: String?
    var set: Int?
    var plannedDurationSeconds: Int?
    var intensityPlanned: String?
    var recordedDurationSeconds: Int64?
    var exerciseDate: Int64?
    var originalTimestamp: Int64?
    var modifiedTimestamp: Int64?
    var comments: String?
}

struct StretchDTO: Codable {
    var id: String
    var stretchType: String?
    var stretchName: String?
    var set: Int?
    var plannedDurationSeconds: Int?
    var recordedDurationSeconds: Int64?
    var sessionDate: Int64?
    var originalTimestamp: Int64?
    var modifiedTimestamp: Int64?
    var comments: String?
}

struct ColdBathDTO: Codable {
    var id: String
    var location: String?
    var waterTemperature: String?
    var recordedDurationSeconds: Int64?
    var sessionDate: Int64?
    var originalTimestamp: Int64?
    var modifiedTimestamp: Int64?
    var comments: String?
}

struct TheoryDTO: Codable {
    var id: String
    var name: String
    var shortDescription: String
    var detailedDescription: String
    var workoutDetails: String
    var notes: String
    var updatedAt: Int64
    var sortOrder: Int = 0
    var category: String = TheoryCategory.other
}

struct TheoryVersionDTO: Codable {
    var rowId: Int64?
    var theoryId: String
    var versionTimestamp: Int64
    var name: String
    var shortDescription: String
    var detailedDescription: String
    var workoutDetails: String
    var notes: String
    var category: String = TheoryCategory.other
}

enum ExportPayloadMapper {
    static func exerciseToDTO(_ e: ExerciseLog) -> ExerciseDTO {
        ExerciseDTO(
            id: e.id,
            set: e.setCount,
            rep: e.rep,
            load: e.loadKg,
            exercisename: e.exercisename,
            unit: e.unit,
            comments: e.comments,
            originalTimestamp: e.originalTimestamp,
            modifiedTimestamp: e.modifiedTimestamp
        )
    }

    static func exerciseFromDTO(_ d: ExerciseDTO) -> ExerciseLog {
        ExerciseLog(
            id: d.id,
            setCount: d.set,
            rep: d.rep,
            loadKg: d.load,
            exercisename: d.exercisename,
            unit: d.unit.isEmpty ? "kg" : d.unit,
            comments: d.comments,
            originalTimestamp: d.originalTimestamp,
            modifiedTimestamp: d.modifiedTimestamp
        )
    }

    static func cardioToDTO(_ c: CardioLog) -> CardioDTO {
        CardioDTO(
            id: c.id,
            exerciseType: c.exerciseType,
            exercisename: c.exercisename,
            set: c.setValue,
            plannedDurationSeconds: c.plannedDurationSeconds,
            intensityPlanned: c.intensityPlanned,
            recordedDurationSeconds: c.recordedDurationSeconds,
            exerciseDate: c.exerciseDate,
            originalTimestamp: c.originalTimestamp,
            modifiedTimestamp: c.modifiedTimestamp,
            comments: c.comments
        )
    }

    static func cardioFromDTO(_ d: CardioDTO) -> CardioLog {
        CardioLog(
            id: d.id,
            exerciseType: d.exerciseType,
            exercisename: d.exercisename,
            setValue: d.set,
            plannedDurationSeconds: d.plannedDurationSeconds,
            intensityPlanned: d.intensityPlanned,
            recordedDurationSeconds: d.recordedDurationSeconds,
            exerciseDate: d.exerciseDate,
            originalTimestamp: d.originalTimestamp,
            modifiedTimestamp: d.modifiedTimestamp,
            comments: d.comments
        )
    }

    static func stretchToDTO(_ s: StretchLog) -> StretchDTO {
        StretchDTO(
            id: s.id,
            stretchType: s.stretchType,
            stretchName: s.stretchName,
            set: s.setValue,
            plannedDurationSeconds: s.plannedDurationSeconds,
            recordedDurationSeconds: s.recordedDurationSeconds,
            sessionDate: s.sessionDate,
            originalTimestamp: s.originalTimestamp,
            modifiedTimestamp: s.modifiedTimestamp,
            comments: s.comments
        )
    }

    static func stretchFromDTO(_ d: StretchDTO) -> StretchLog {
        StretchLog(
            id: d.id,
            stretchType: d.stretchType,
            stretchName: d.stretchName,
            setValue: d.set,
            plannedDurationSeconds: d.plannedDurationSeconds,
            recordedDurationSeconds: d.recordedDurationSeconds,
            sessionDate: d.sessionDate,
            originalTimestamp: d.originalTimestamp,
            modifiedTimestamp: d.modifiedTimestamp,
            comments: d.comments
        )
    }

    static func coldToDTO(_ b: ColdBathLog) -> ColdBathDTO {
        ColdBathDTO(
            id: b.id,
            location: b.location,
            waterTemperature: b.waterTemperature,
            recordedDurationSeconds: b.recordedDurationSeconds,
            sessionDate: b.sessionDate,
            originalTimestamp: b.originalTimestamp,
            modifiedTimestamp: b.modifiedTimestamp,
            comments: b.comments
        )
    }

    static func coldFromDTO(_ d: ColdBathDTO) -> ColdBathLog {
        ColdBathLog(
            id: d.id,
            location: d.location,
            waterTemperature: d.waterTemperature,
            recordedDurationSeconds: d.recordedDurationSeconds,
            sessionDate: d.sessionDate,
            originalTimestamp: d.originalTimestamp,
            modifiedTimestamp: d.modifiedTimestamp,
            comments: d.comments
        )
    }

    static func theoryToDTO(_ t: TheoryEntry) -> TheoryDTO {
        TheoryDTO(
            id: t.id,
            name: t.name,
            shortDescription: t.shortDescription,
            detailedDescription: t.detailedDescription,
            workoutDetails: t.workoutDetails,
            notes: t.notes,
            updatedAt: t.updatedAt,
            sortOrder: t.sortOrder,
            category: t.category
        )
    }

    static func theoryFromDTO(_ d: TheoryDTO) -> TheoryEntry {
        TheoryEntry(
            id: d.id,
            name: d.name,
            shortDescription: d.shortDescription,
            detailedDescription: d.detailedDescription,
            workoutDetails: d.workoutDetails,
            notes: d.notes,
            updatedAt: d.updatedAt,
            sortOrder: d.sortOrder,
            category: TheoryCategory.normalize(d.category)
        )
    }

    static func versionStableKey(theoryId: String, versionTimestamp: Int64, rowId: Int64?) -> String {
        if let rowId, rowId != 0 {
            return "\(theoryId)#r\(rowId)"
        }
        return "\(theoryId)#t\(versionTimestamp)"
    }

    static func versionToDTO(_ v: TheoryVersionEntry) -> TheoryVersionDTO {
        TheoryVersionDTO(
            rowId: nil,
            theoryId: v.theoryId,
            versionTimestamp: v.versionTimestamp,
            name: v.name,
            shortDescription: v.shortDescription,
            detailedDescription: v.detailedDescription,
            workoutDetails: v.workoutDetails,
            notes: v.notes,
            category: v.category
        )
    }

    static func versionFromDTO(_ d: TheoryVersionDTO) -> TheoryVersionEntry {
        let key = versionStableKey(theoryId: d.theoryId, versionTimestamp: d.versionTimestamp, rowId: d.rowId)
        return TheoryVersionEntry(
            stableKey: key,
            theoryId: d.theoryId,
            versionTimestamp: d.versionTimestamp,
            name: d.name,
            shortDescription: d.shortDescription,
            detailedDescription: d.detailedDescription,
            workoutDetails: d.workoutDetails,
            notes: d.notes,
            category: TheoryCategory.normalize(d.category)
        )
    }
}
