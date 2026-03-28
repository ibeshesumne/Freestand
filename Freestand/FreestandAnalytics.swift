//
//  FreestandAnalytics.swift
//  Freestand
//
//  Port of Android SessionLoadAnalysis helpers.
//

import Foundation

struct DailySessionLoadSummary: Hashable {
    var dateKey: String
    var totalLoadKg: Double
    var distinctExerciseCount: Int
    var previousDayTotalLoadKg: Double?
}

struct DailyStretchDurationSummary: Hashable {
    var dateKey: String
    var totalSeconds: Int64
    var sessionCount: Int
    var previousDayTotalSeconds: Int64?
}

struct DailyCardioDurationSummary: Hashable {
    var dateKey: String
    var totalSeconds: Int64
    var sessionCount: Int
    var previousDayTotalSeconds: Int64?
}

struct DailyColdBathDurationSummary: Hashable {
    var dateKey: String
    var totalSeconds: Int64
    var sessionCount: Int
    var previousDayTotalSeconds: Int64?
}

struct DailyActivityRow: Hashable {
    var dateKey: String
    var volumeKg: Double
    var cardioMinutes: Int
    var stretchMinutes: Int
    var coldMinutes: Int
}

struct DurationDailySummary: Hashable {
    var dateKey: String
    var cardioMinutes: Int
    var stretchMinutes: Int
    var coldMinutes: Int
    var previousDayTotalMinutes: Int?

    var totalMinutes: Int { cardioMinutes + stretchMinutes + coldMinutes }
}

enum FreestandAnalytics {
    static func stretchSessionDateKey(_ s: StretchLog) -> String? {
        let ts = s.sessionDate ?? s.originalTimestamp
        return FreestandFormatting.exerciseDateKey(originalTimestamp: ts)
    }

    static func cardioSessionDateKey(_ c: CardioLog) -> String? {
        let ts = c.exerciseDate ?? c.originalTimestamp
        return FreestandFormatting.exerciseDateKey(originalTimestamp: ts)
    }

    static func coldBathSessionDateKey(_ b: ColdBathLog) -> String? {
        let ts = b.sessionDate ?? b.originalTimestamp
        return FreestandFormatting.exerciseDateKey(originalTimestamp: ts)
    }

    static func buildDailyStretchDurationSummaries(stretches: [StretchLog]) -> [DailyStretchDurationSummary] {
        var byDate: [String: [StretchLog]] = [:]
        for s in stretches {
            guard let key = stretchSessionDateKey(s) else { continue }
            byDate[key, default: []].append(s)
        }
        let sortedDesc = byDate.keys.sorted(by: >)
        return sortedDesc.enumerated().map { index, dateKey in
            let list = byDate[dateKey] ?? []
            let total = list.reduce(Int64(0)) { $0 + max($1.recordedDurationSeconds ?? 0, 0) }
            let prev: Int64?
            if index < sortedDesc.count - 1 {
                let prevKey = sortedDesc[index + 1]
                prev = (byDate[prevKey] ?? []).reduce(Int64(0)) { $0 + max($1.recordedDurationSeconds ?? 0, 0) }
            } else {
                prev = nil
            }
            return DailyStretchDurationSummary(
                dateKey: dateKey,
                totalSeconds: total,
                sessionCount: list.count,
                previousDayTotalSeconds: prev
            )
        }
    }

    static func buildDailyCardioDurationSummaries(cardio: [CardioLog]) -> [DailyCardioDurationSummary] {
        var byDate: [String: [CardioLog]] = [:]
        for c in cardio {
            guard let key = cardioSessionDateKey(c) else { continue }
            byDate[key, default: []].append(c)
        }
        let sortedDesc = byDate.keys.sorted(by: >)
        return sortedDesc.enumerated().map { index, dateKey in
            let list = byDate[dateKey] ?? []
            let total = list.reduce(Int64(0)) { $0 + max($1.recordedDurationSeconds ?? 0, 0) }
            let prev: Int64?
            if index < sortedDesc.count - 1 {
                let prevKey = sortedDesc[index + 1]
                prev = (byDate[prevKey] ?? []).reduce(Int64(0)) { $0 + max($1.recordedDurationSeconds ?? 0, 0) }
            } else {
                prev = nil
            }
            return DailyCardioDurationSummary(
                dateKey: dateKey,
                totalSeconds: total,
                sessionCount: list.count,
                previousDayTotalSeconds: prev
            )
        }
    }

    static func buildDailyColdBathDurationSummaries(sessions: [ColdBathLog]) -> [DailyColdBathDurationSummary] {
        var byDate: [String: [ColdBathLog]] = [:]
        for b in sessions {
            guard let key = coldBathSessionDateKey(b) else { continue }
            byDate[key, default: []].append(b)
        }
        let sortedDesc = byDate.keys.sorted(by: >)
        return sortedDesc.enumerated().map { index, dateKey in
            let list = byDate[dateKey] ?? []
            let total = list.reduce(Int64(0)) { $0 + max($1.recordedDurationSeconds ?? 0, 0) }
            let prev: Int64?
            if index < sortedDesc.count - 1 {
                let prevKey = sortedDesc[index + 1]
                prev = (byDate[prevKey] ?? []).reduce(Int64(0)) { $0 + max($1.recordedDurationSeconds ?? 0, 0) }
            } else {
                prev = nil
            }
            return DailyColdBathDurationSummary(
                dateKey: dateKey,
                totalSeconds: total,
                sessionCount: list.count,
                previousDayTotalSeconds: prev
            )
        }
    }

    static func buildDailySessionLoadSummaries(exercises: [ExerciseLog]) -> [DailySessionLoadSummary] {
        var byDate: [String: [ExerciseLog]] = [:]
        for e in exercises {
            guard let key = FreestandFormatting.exerciseDateKey(originalTimestamp: e.originalTimestamp) else { continue }
            byDate[key, default: []].append(e)
        }
        let sortedDesc = byDate.keys.sorted(by: >)
        return sortedDesc.enumerated().map { index, dateKey in
            let list = byDate[dateKey] ?? []
            let total = list.reduce(0.0) { $0 + $1.volumeKg() }
            let distinct = Set(list.compactMap { $0.exercisename?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }).count
            let prev: Double?
            if index < sortedDesc.count - 1 {
                let prevKey = sortedDesc[index + 1]
                prev = (byDate[prevKey] ?? []).reduce(0.0) { $0 + $1.volumeKg() }
            } else {
                prev = nil
            }
            return DailySessionLoadSummary(
                dateKey: dateKey,
                totalLoadKg: total,
                distinctExerciseCount: distinct,
                previousDayTotalLoadKg: prev
            )
        }
    }

    static func buildDailyActivityRows(
        exercises: [ExerciseLog],
        cardio: [CardioLog],
        stretches: [StretchLog],
        coldBaths: [ColdBathLog]
    ) -> [DailyActivityRow] {
        var liftByDay: [String: Double] = [:]
        for e in exercises {
            guard let key = FreestandFormatting.exerciseDateKey(originalTimestamp: e.originalTimestamp) else { continue }
            liftByDay[key, default: 0] += e.volumeKg()
        }

        var cardioSec: [String: Int64] = [:]
        for c in cardio {
            let ts = c.exerciseDate ?? c.originalTimestamp
            guard let ts, ts > 0, let key = FreestandFormatting.exerciseDateKey(originalTimestamp: ts) else { continue }
            cardioSec[key, default: 0] += max(c.recordedDurationSeconds ?? 0, 0)
        }

        var stretchSec: [String: Int64] = [:]
        for s in stretches {
            let ts = s.sessionDate ?? s.originalTimestamp
            guard let ts, ts > 0, let key = FreestandFormatting.exerciseDateKey(originalTimestamp: ts) else { continue }
            stretchSec[key, default: 0] += max(s.recordedDurationSeconds ?? 0, 0)
        }

        var coldSec: [String: Int64] = [:]
        for b in coldBaths {
            let ts = b.sessionDate ?? b.originalTimestamp
            guard let ts, ts > 0, let key = FreestandFormatting.exerciseDateKey(originalTimestamp: ts) else { continue }
            coldSec[key, default: 0] += max(b.recordedDurationSeconds ?? 0, 0)
        }

        let allKeys = Set(liftByDay.keys).union(cardioSec.keys).union(stretchSec.keys).union(coldSec.keys)
        return allKeys.sorted(by: >).map { key in
            DailyActivityRow(
                dateKey: key,
                volumeKg: liftByDay[key] ?? 0,
                cardioMinutes: FreestandFormatting.secondsToMinutesCeil(cardioSec[key]),
                stretchMinutes: FreestandFormatting.secondsToMinutesCeil(stretchSec[key]),
                coldMinutes: FreestandFormatting.secondsToMinutesCeil(coldSec[key])
            )
        }
    }

    static func buildDurationDailySummaries(rows: [DailyActivityRow]) -> [DurationDailySummary] {
        let filtered = rows.filter { $0.cardioMinutes > 0 || $0.stretchMinutes > 0 || $0.coldMinutes > 0 }
            .sorted { $0.dateKey > $1.dateKey }
        return filtered.enumerated().map { index, row in
            let prevRow = filtered[safe: index + 1]
            let prevTotal = prevRow.map { $0.cardioMinutes + $0.stretchMinutes + $0.coldMinutes }
            return DurationDailySummary(
                dateKey: row.dateKey,
                cardioMinutes: row.cardioMinutes,
                stretchMinutes: row.stretchMinutes,
                coldMinutes: row.coldMinutes,
                previousDayTotalMinutes: prevTotal
            )
        }
    }

    static func formatVolumeKg(_ kg: Double) -> String {
        String(format: "%.1f kg", locale: .current, kg)
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        guard index >= 0, index < count else { return nil }
        return self[index]
    }
}
