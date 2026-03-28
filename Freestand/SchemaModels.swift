//
//  SchemaModels.swift
//  Freestand
//
//  SwiftData models aligned with Android Room entities (freestandbody_v7).
//

import Foundation
import SwiftData

@Model
final class ExerciseLog {
    @Attribute(.unique) var id: String
    /// Matches Room column `set` (set count for this log row).
    var setCount: Int?
    var rep: Int?
    /// Always stored in kg (same as Android).
    var loadKg: Double?
    var exercisename: String?
    var unit: String
    var comments: String?
    var originalTimestamp: Int64?
    var modifiedTimestamp: Int64?

    init(
        id: String,
        setCount: Int? = nil,
        rep: Int? = nil,
        loadKg: Double? = nil,
        exercisename: String? = nil,
        unit: String = "kg",
        comments: String? = nil,
        originalTimestamp: Int64? = nil,
        modifiedTimestamp: Int64? = nil
    ) {
        self.id = id
        self.setCount = setCount
        self.rep = rep
        self.loadKg = loadKg
        self.exercisename = exercisename
        self.unit = unit
        self.comments = comments
        self.originalTimestamp = originalTimestamp
        self.modifiedTimestamp = modifiedTimestamp
    }
}

@Model
final class CardioLog {
    @Attribute(.unique) var id: String
    var exerciseType: String?
    var exercisename: String?
    var setValue: Int?
    var plannedDurationSeconds: Int?
    var intensityPlanned: String?
    var recordedDurationSeconds: Int64?
    var exerciseDate: Int64?
    var originalTimestamp: Int64?
    var modifiedTimestamp: Int64?
    var comments: String?

    init(
        id: String,
        exerciseType: String? = nil,
        exercisename: String? = nil,
        setValue: Int? = nil,
        plannedDurationSeconds: Int? = nil,
        intensityPlanned: String? = nil,
        recordedDurationSeconds: Int64? = nil,
        exerciseDate: Int64? = nil,
        originalTimestamp: Int64? = nil,
        modifiedTimestamp: Int64? = nil,
        comments: String? = nil
    ) {
        self.id = id
        self.exerciseType = exerciseType
        self.exercisename = exercisename
        self.setValue = setValue
        self.plannedDurationSeconds = plannedDurationSeconds
        self.intensityPlanned = intensityPlanned
        self.recordedDurationSeconds = recordedDurationSeconds
        self.exerciseDate = exerciseDate
        self.originalTimestamp = originalTimestamp
        self.modifiedTimestamp = modifiedTimestamp
        self.comments = comments
    }
}

@Model
final class StretchLog {
    @Attribute(.unique) var id: String
    var stretchType: String?
    var stretchName: String?
    var setValue: Int?
    var plannedDurationSeconds: Int?
    var recordedDurationSeconds: Int64?
    var sessionDate: Int64?
    var originalTimestamp: Int64?
    var modifiedTimestamp: Int64?
    var comments: String?

    init(
        id: String,
        stretchType: String? = nil,
        stretchName: String? = nil,
        setValue: Int? = nil,
        plannedDurationSeconds: Int? = nil,
        recordedDurationSeconds: Int64? = nil,
        sessionDate: Int64? = nil,
        originalTimestamp: Int64? = nil,
        modifiedTimestamp: Int64? = nil,
        comments: String? = nil
    ) {
        self.id = id
        self.stretchType = stretchType
        self.stretchName = stretchName
        self.setValue = setValue
        self.plannedDurationSeconds = plannedDurationSeconds
        self.recordedDurationSeconds = recordedDurationSeconds
        self.sessionDate = sessionDate
        self.originalTimestamp = originalTimestamp
        self.modifiedTimestamp = modifiedTimestamp
        self.comments = comments
    }
}

@Model
final class ColdBathLog {
    @Attribute(.unique) var id: String
    var location: String?
    var waterTemperature: String?
    var recordedDurationSeconds: Int64?
    var sessionDate: Int64?
    var originalTimestamp: Int64?
    var modifiedTimestamp: Int64?
    var comments: String?

    init(
        id: String,
        location: String? = nil,
        waterTemperature: String? = nil,
        recordedDurationSeconds: Int64? = nil,
        sessionDate: Int64? = nil,
        originalTimestamp: Int64? = nil,
        modifiedTimestamp: Int64? = nil,
        comments: String? = nil
    ) {
        self.id = id
        self.location = location
        self.waterTemperature = waterTemperature
        self.recordedDurationSeconds = recordedDurationSeconds
        self.sessionDate = sessionDate
        self.originalTimestamp = originalTimestamp
        self.modifiedTimestamp = modifiedTimestamp
        self.comments = comments
    }
}

@Model
final class TheoryEntry {
    @Attribute(.unique) var id: String
    var name: String
    var shortDescription: String
    var detailedDescription: String
    var workoutDetails: String
    var notes: String
    var updatedAt: Int64
    var sortOrder: Int
    var category: String

    init(
        id: String,
        name: String,
        shortDescription: String,
        detailedDescription: String,
        workoutDetails: String,
        notes: String,
        updatedAt: Int64,
        sortOrder: Int = 0,
        category: String = TheoryCategory.other
    ) {
        self.id = id
        self.name = name
        self.shortDescription = shortDescription
        self.detailedDescription = detailedDescription
        self.workoutDetails = workoutDetails
        self.notes = notes
        self.updatedAt = updatedAt
        self.sortOrder = sortOrder
        self.category = category
    }
}

/// Version history row; `stableKey` replaces Room auto rowId for SwiftData identity.
@Model
final class TheoryVersionEntry {
    @Attribute(.unique) var stableKey: String
    var theoryId: String
    var versionTimestamp: Int64
    var name: String
    var shortDescription: String
    var detailedDescription: String
    var workoutDetails: String
    var notes: String
    var category: String

    init(
        stableKey: String,
        theoryId: String,
        versionTimestamp: Int64,
        name: String,
        shortDescription: String,
        detailedDescription: String,
        workoutDetails: String,
        notes: String,
        category: String
    ) {
        self.stableKey = stableKey
        self.theoryId = theoryId
        self.versionTimestamp = versionTimestamp
        self.name = name
        self.shortDescription = shortDescription
        self.detailedDescription = detailedDescription
        self.workoutDetails = workoutDetails
        self.notes = notes
        self.category = category
    }
}

enum TheoryCategory {
    static let resistance = "resistance"
    static let stretch = "stretch"
    static let cardio = "cardio"
    static let medicalBone = "medical_bone"
    static let other = "other"

    static let orderedKeys = [resistance, stretch, cardio, medicalBone, other]

    static func normalize(_ key: String?) -> String {
        let k = key?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return orderedKeys.contains(k) ? k : other
    }

    static func sortIndex(_ key: String) -> Int {
        switch normalize(key) {
        case resistance: return 0
        case stretch: return 1
        case cardio: return 2
        case medicalBone: return 3
        default: return 4
        }
    }

    static func label(_ key: String) -> String {
        switch normalize(key) {
        case resistance: return "Resistance"
        case stretch: return "Stretch"
        case cardio: return "Cardio"
        case medicalBone: return "Medical / bone"
        default: return "Other"
        }
    }
}
