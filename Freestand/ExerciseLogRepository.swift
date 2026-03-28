//
//  ExerciseLogRepository.swift
//  Freestand
//

import Foundation
import SwiftData

enum ExerciseLogRepository {
    private static var aliases: ExerciseAliasConfig { ExerciseAliasRegistry.shared }

    static func allSorted(context: ModelContext) throws -> [ExerciseLog] {
        let d = FetchDescriptor<ExerciseLog>(
            sortBy: [SortDescriptor(\.originalTimestamp, order: .reverse)]
        )
        return try context.fetch(d)
    }

    static func newId() -> String { UUID().uuidString }

    static func distinctExerciseNamesForAutocomplete(context: ModelContext) throws -> [String] {
        let rows = try allSorted(context: context).filter { !($0.exercisename ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        var byKey: [String: ExerciseLog] = [:]
        for row in rows {
            let name = row.exercisename!.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = aliases.comparisonKey(displayName: name)
            if let existing = byKey[key] {
                let et = row.originalTimestamp ?? Int64.max
                let eo = existing.originalTimestamp ?? Int64.max
                if et < eo { byKey[key] = row }
            } else {
                byKey[key] = row
            }
        }
        return byKey.values.compactMap { $0.exercisename }.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    static func canonicalExerciseNameIfDuplicate(name: String, excludeId: String?, context: ModelContext) throws -> String? {
        let n = aliases.comparisonKey(displayName: name)
        if n.isEmpty { return nil }
        let rows = try allSorted(context: context).filter { row in
            (excludeId == nil || row.id != excludeId) &&
                !(row.exercisename ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                aliases.comparisonKey(displayName: row.exercisename!) == n
        }
        guard let earliest = rows.min(by: { ($0.originalTimestamp ?? Int64.max) < ($1.originalTimestamp ?? Int64.max) }),
              let en = earliest.exercisename
        else { return nil }
        let preferred = aliases.preferredCanonicalDisplayIfKnown(displayName: en)
        return preferred ?? en
    }

    static func fuzzySuggestionForExerciseName(name: String, context: ModelContext) throws -> String? {
        let n = aliases.comparisonKey(displayName: name)
        if n.count < 4 { return nil }
        let candidates = try distinctExerciseNamesForAutocomplete(context: context)
        let maxDist = n.count <= 32 ? 2 : 3
        var bestName: String?
        var bestDist = Int.max
        for c in candidates {
            let cn = aliases.comparisonKey(displayName: c)
            if cn == n { continue }
            if aliases.isFuzzyBlocked(displayA: name, displayB: c) { continue }
            let d = FreestandFormatting.levenshteinDistance(n, cn)
            if d < 1 || d > maxDist { continue }
            if bestName == nil || d < bestDist || (d == bestDist && c < bestName!) {
                bestDist = d
                bestName = c
            }
        }
        guard let cand = bestName else { return nil }
        return aliases.preferredCanonicalDisplayIfKnown(displayName: cand) ?? cand
    }

    static func allDistinctExerciseNamesForMerge(context: ModelContext) throws -> [String] {
        try allSorted(context: context)
            .compactMap { $0.exercisename?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .uniquedPreserveOrder()
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    @discardableResult
    static func mergeExerciseName(from source: String, to target: String, context: ModelContext) throws -> Int {
        let s = source.trimmingCharacters(in: .whitespacesAndNewlines)
        let t = target.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty || t.isEmpty || s == t { return 0 }
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        let rows = try allSorted(context: context).filter { $0.exercisename == s }
        for row in rows {
            row.exercisename = t
            row.modifiedTimestamp = now
        }
        try context.save()
        return rows.count
    }
}

private extension [String] {
    func uniquedPreserveOrder() -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for s in self {
            if seen.insert(s).inserted { out.append(s) }
        }
        return out
    }
}
