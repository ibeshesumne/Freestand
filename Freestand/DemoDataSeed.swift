//
//  DemoDataSeed.swift
//  Freestand
//
//  Port of Android TestDataSeed (IDs prefixed with seedFsDemo).
//

import Foundation
import SwiftData

enum DemoDataSeed {
    static let idPrefix = "seedFsDemo"

    static func loadThirtyDayDemo(context: ModelContext) throws {
        try ExportImportService.deleteDemoSeed(context: context)

        let strengthNames = [
            "Bench press", "Squat", "Romanian deadlift", "Pull-up", "Overhead press",
            "Barbell row", "Leg press", "Lateral raise", "Cable fly", "Bulgarian split squat",
        ]
        let cardioTypes = ["Row", "Run Track", "Cycle Machine", "Stairmaster", "Run Machine"]
        let stretchTypes = ["Hamstring", "Hip Flexor", "Shoulder Mobility", "Spinal Twist", "Quad", "Chest Opener"]

        var seq = 0
        func nextId(_ kind: String) -> String {
            seq += 1
            return "\(idPrefix)-\(kind)-\(seq)"
        }

        func startOfDayMillis(daysAgo: Int) -> Int64 {
            let cal = Calendar.current
            let start = cal.startOfDay(for: Date())
            guard let day = cal.date(byAdding: .day, value: -daysAgo, to: start) else { return 0 }
            return Int64(day.timeIntervalSince1970 * 1000)
        }

        for dayOffset in 0 ..< 30 {
            let daysAgo = 29 - dayOffset
            let dayStart = startOfDayMillis(daysAgo: daysAgo)
            let numStrength = 1 + (dayOffset % 4)
            var hour = 6 + (dayOffset % 4)

            for ex in 0 ..< numStrength {
                let name = strengthNames[(dayOffset + ex) % strengthNames.count]
                let ts = dayStart + Int64(hour * 3_600_000 + ex * 900_000)
                hour = min(hour + 2, 20)
                let e = ExerciseLog(
                    id: nextId("e"),
                    setCount: 1 + ex % 3,
                    rep: 5 + (dayOffset + ex) % 8,
                    loadKg: 35.0 + Double((dayOffset * 3 + ex * 11) % 95),
                    exercisename: name,
                    unit: "kg",
                    comments: nil,
                    originalTimestamp: ts,
                    modifiedTimestamp: ts
                )
                context.insert(e)
            }

            if dayOffset % 2 == 0 {
                let c = CardioLog(
                    id: nextId("c"),
                    exerciseType: cardioTypes[dayOffset % cardioTypes.count],
                    exercisename: nil,
                    setValue: nil,
                    plannedDurationSeconds: nil,
                    intensityPlanned: "moderate",
                    recordedDurationSeconds: Int64(1_200 + (dayOffset * 97) % 2_400),
                    exerciseDate: dayStart + Int64(10 * 3_600_000),
                    originalTimestamp: dayStart,
                    modifiedTimestamp: dayStart,
                    comments: nil
                )
                context.insert(c)
            }

            let s = StretchLog(
                id: nextId("s"),
                stretchType: stretchTypes[dayOffset % stretchTypes.count],
                stretchName: "Demo stretch",
                setValue: nil,
                plannedDurationSeconds: nil,
                recordedDurationSeconds: Int64(300 + (dayOffset * 61) % 600),
                sessionDate: dayStart + Int64(14 * 3_600_000),
                originalTimestamp: dayStart,
                modifiedTimestamp: dayStart,
                comments: nil
            )
            context.insert(s)

            if dayOffset % 3 == 0 {
                let b = ColdBathLog(
                    id: nextId("b"),
                    location: "Tub",
                    waterTemperature: "\(10 + dayOffset % 6)°C",
                    recordedDurationSeconds: Int64(120 + (dayOffset * 13) % 300),
                    sessionDate: dayStart + Int64(19 * 3_600_000),
                    originalTimestamp: dayStart,
                    modifiedTimestamp: dayStart,
                    comments: nil
                )
                context.insert(b)
            }
        }

        try context.save()
    }
}
