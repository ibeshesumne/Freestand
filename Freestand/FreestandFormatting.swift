//
//  FreestandFormatting.swift
//  Freestand
//

import Foundation

enum FreestandFormatting {
    private static let listDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = .current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static let dateKeyInput: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func formatListDateMillis(_ millis: Int64?) -> String {
        guard let millis, millis > 0 else { return "—" }
        let d = Date(timeIntervalSince1970: TimeInterval(millis) / 1000)
        return listDateFormatter.string(from: d)
    }

    static func exerciseDateKey(originalTimestamp: Int64?) -> String? {
        guard let ts = originalTimestamp, ts > 0 else { return nil }
        let d = Date(timeIntervalSince1970: TimeInterval(ts) / 1000)
        var cal = Calendar.current
        cal.timeZone = TimeZone.current
        let y = cal.component(.year, from: d)
        let m = cal.component(.month, from: d)
        let day = cal.component(.day, from: d)
        return String(format: "%04d-%02d-%02d", y, m, day)
    }

    static func formatDateKeyAbbreviated(_ dateKey: String) -> String {
        let parts = dateKey.split(separator: "-")
        guard parts.count == 3, parts[0].count == 4 else { return dateKey }
        let yy = String(parts[0].suffix(2))
        return "\(yy)-\(parts[1])-\(parts[2])"
    }

    static func formatDateKeyLong(_ dateKey: String) -> String {
        guard let d = dateKeyInput.date(from: dateKey) else { return dateKey }
        let out = DateFormatter()
        out.locale = .current
        out.dateStyle = .full
        out.timeStyle = .none
        return out.string(from: d)
    }

    static func lbsToKg(_ lbs: Double) -> Double { lbs * 0.45359237 }
    static func kgToLbs(_ kg: Double) -> Double { kg / 0.45359237 }

    static func displayLoad(kg: Double?, unit: String?) -> String {
        guard let kg else { return "—" }
        if unit == "lbs" {
            return String(format: "%.1f lbs", kgToLbs(kg))
        }
        return String(format: "%.1f kg", kg)
    }

    static func inputLoadToKg(value: Double, unit: String) -> Double {
        unit == "lbs" ? lbsToKg(value) : value
    }

    static func kgToInputValue(kg: Double?, unit: String?) -> Double {
        guard let kg else { return 0 }
        return unit == "lbs" ? kgToLbs(kg) : kg
    }

    /// Pure string normalization; safe to call from nonisolated alias / dedup code.
    nonisolated static func normalizeExerciseNameForDedup(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
    }

    static func levenshteinDistance(_ a: String, _ b: String) -> Int {
        if a == b { return 0 }
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        let m = a.count
        let n = b.count
        let ac = Array(a)
        let bc = Array(b)
        var prev = Array(0 ... n)
        for i in 1 ... m {
            var cur = [Int](repeating: 0, count: n + 1)
            cur[0] = i
            for j in 1 ... n {
                let cost = ac[i - 1] == bc[j - 1] ? 0 : 1
                cur[j] = min(cur[j - 1] + 1, prev[j] + 1, prev[j - 1] + cost)
            }
            prev = cur
        }
        return prev[n]
    }

    static func secondsToMinutesCeil(_ totalSeconds: Int64?) -> Int {
        guard let s = totalSeconds, s > 0 else { return 0 }
        return Int((s + 59) / 60)
    }

    static func formatDurationHMS(_ seconds: Int64) -> String {
        let s = max(0, seconds)
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, sec)
        }
        return String(format: "%d:%02d", m, sec)
    }

    static func displayTimestampExercise(_ e: ExerciseLog) -> Int64? {
        let t = e.modifiedTimestamp ?? e.originalTimestamp
        guard let t, t > 0 else { return nil }
        return t
    }

    static func displayTimestampCardio(_ c: CardioLog) -> Int64? {
        let t = c.exerciseDate ?? c.modifiedTimestamp ?? c.originalTimestamp
        guard let t, t > 0 else { return nil }
        return t
    }

    static func displayTimestampStretch(_ s: StretchLog) -> Int64? {
        let t = s.sessionDate ?? s.modifiedTimestamp ?? s.originalTimestamp
        guard let t, t > 0 else { return nil }
        return t
    }

    static func displayTimestampCold(_ b: ColdBathLog) -> Int64? {
        let t = b.sessionDate ?? b.modifiedTimestamp ?? b.originalTimestamp
        guard let t, t > 0 else { return nil }
        return t
    }
}

extension ExerciseLog {
    func volumeKg() -> Double {
        let loadVal = loadKg ?? 0
        let repVal = Double(rep ?? 0)
        let setCount = max(setCount ?? 1, 1)
        return loadVal * repVal * Double(setCount)
    }
}
