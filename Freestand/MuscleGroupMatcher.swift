//
//  MuscleGroupMatcher.swift
//  Freestand
//

import Foundation

enum MuscleGroupMatcher {
    private static let commonWords: Set<String> = [
        "press", "up", "down", "machine", "barbell", "dumbbell", "cable", "grip",
        "wide", "narrow", "incline", "decline", "seated", "standing", "lying",
        "kneeling", "bent", "over", "front", "rear", "side", "alternate",
        "single", "double", "easy", "hard", "low", "high", "medium", "back",
    ]

    private static let commonPatterns: [(String, String)] = [
        ("bench press", "Chest"), ("bench", "Chest"), ("squat", "Legs"), ("deadlift", "Back"),
        ("bicep curl", "Biceps"), ("curl", "Biceps"), ("overhead press", "Shoulders"),
        ("shoulder press", "Shoulders"), ("lat pulldown", "Back"), ("pulldown", "Back"),
        ("row", "Back"), ("pullup", "Back"), ("pull up", "Back"), ("pushup", "Chest"),
        ("push up", "Chest"), ("dip", "Triceps"), ("overhead triceps extension", "Triceps"),
        ("triceps extension", "Triceps"), ("tricep extension", "Triceps"),
        ("leg extensions", "Legs (Quadriceps)"), ("leg extension", "Legs (Quadriceps)"),
        ("legs extension", "Legs (Quadriceps)"), ("thigh extension", "Legs (Quadriceps)"),
        ("hyperextension", "Back"), ("lateral raise", "Shoulders"), ("front raise", "Shoulders"),
        ("rear raise", "Shoulders"), ("fly", "Chest"), ("leg press", "Legs"), ("calf raise", "Calves"),
    ].sorted { $0.0.count > $1.0.count }

    static func createMovementsMap(from movements: [Movement]) -> [String: String] {
        Dictionary(
            movements.map { ($0.name.lowercased(), $0.muscleGroup) },
            uniquingKeysWith: { existing, _ in existing }
        )
    }

    static func findBestMuscleGroupMatch(exerciseName: String, movementsMap: [String: String]) -> String {
        let ex = exerciseName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let exact = movementsMap.first(where: { $0.key == ex })?.value { return exact }
        if let p = findPatternMatch(exerciseName: ex) { return p }
        if let c = movementsMap.first(where: { ex.contains($0.key) || $0.key.contains(ex) })?.value {
            return c
        }
        if let w = findWordMatch(exerciseName: ex, movementsMap: movementsMap) { return w }
        if let f = findFuzzyMatch(exerciseName: ex, movementsMap: movementsMap) { return f }
        return "Unknown"
    }

    private static func findPatternMatch(exerciseName: String) -> String? {
        commonPatterns.first { exerciseName.contains($0.0) }?.1
    }

    private static func findWordMatch(exerciseName: String, movementsMap: [String: String]) -> String? {
        let exerciseWords = exerciseName.split(whereSeparator: { $0.isWhitespace }).map(String.init).filter { $0.count > 3 }
        let meaningful = exerciseWords
            .filter { !commonWords.contains($0.lowercased()) }
            .sorted { $0.count > $1.count }
        for exerciseWord in meaningful {
            for (movementName, group) in movementsMap {
                let movementWords = movementName.split(whereSeparator: { $0.isWhitespace }).map(String.init).filter { $0.count > 3 }
                let mw = movementWords.filter { !commonWords.contains($0.lowercased()) }
                if mw.contains(where: { $0.caseInsensitiveCompare(exerciseWord) == .orderedSame }) {
                    return group
                }
            }
        }
        return nil
    }

    private static func findFuzzyMatch(exerciseName: String, movementsMap: [String: String]) -> String? {
        var best: String?
        var bestNorm = Double.greatestFiniteMagnitude
        var count = 0
        for (name, group) in movementsMap {
            count += 1
            if count > 200 { break }
            let d = FreestandFormatting.levenshteinDistance(exerciseName, name)
            let denom = max(exerciseName.count, name.count, 1)
            let norm = Double(d) / Double(denom)
            if norm < bestNorm {
                bestNorm = norm
                best = group
            }
        }
        if bestNorm <= 0.4, let best { return best }
        return nil
    }
}
