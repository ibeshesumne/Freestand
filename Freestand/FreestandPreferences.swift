//
//  FreestandPreferences.swift
//  Freestand
//
//  Mirrors Android SharedPreferences keys in CardioStretchPrefs.kt
//

import Foundation

private enum PrefsKeys {
    static let customCardioTypes = "customCardioTypes"
    static let cardioPickerExtras = "cardioPickerExtras"
    static let customStretchTypes = "customStretchTypes"
    static let stretchPickerExtras = "stretchPickerExtras"
    static let stretchTypeAboutNotes = "stretchTypeAboutNotes"
}

enum FreestandPreferences {
    private static let suite = UserDefaults.standard

    private static let bundledCardioDefaults: [String] = [
        "Walk", "Hike", "Run Track", "Run Machine", "Run Trail",
        "Run Trail; intervals and hill starts", "Cycle Machine", "Row", "Swim",
        "Elliptical", "Stairmaster", "Ski erg", "Jump rope / Skip",
        "Farmers Carry", "Dumbbell Fireman Carry", "Hill starts",
    ]

    private static let defaultStretchTypesFromAndroid: [String] = [
        "Head Stretches", "Shoulder Mobility", "Chest Opener", "Upper Arm",
        "Spinal Twist", "Spinal Mobility", "Core (abs, back, shoulders)",
        "Pelvic Floor Lower Abdominals", "Hip Flexor", "Quad", "Hamstring", "Calf",
    ]

    private static func decodeStringList(_ raw: String?) -> [String] {
        guard let s = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else { return [] }
        if s.hasPrefix("[") {
            guard let data = s.data(using: .utf8),
                  let arr = try? JSONDecoder().decode([String].self, from: data)
            else { return [] }
            return arr.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        }
        return s.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    private static func encodeStringList(_ items: [String]) -> String {
        let data = (try? JSONEncoder().encode(items)) ?? Data()
        return String(data: data, encoding: .utf8) ?? "[]"
    }

    // MARK: - Cardio

    static func defaultCardioTypes() -> [String] { bundledCardioDefaults }

    static func cardioCustomTypes() -> [String] {
        decodeStringList(suite.string(forKey: PrefsKeys.customCardioTypes)).uniquedCaseInsensitive()
    }

    static func cardioPickerExtras() -> [String] {
        decodeStringList(suite.string(forKey: PrefsKeys.cardioPickerExtras)).uniquedCaseInsensitive()
    }

    static func allCardioTypes() -> [String] {
        (bundledCardioDefaults + cardioCustomTypes() + cardioPickerExtras()).uniquedCaseInsensitive()
    }

    static func saveCardioPickerExtra(_ type: String) {
        let t = type.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        var set = Set(cardioPickerExtras().map { $0.lowercased() })
        var list = cardioPickerExtras()
        if set.insert(t.lowercased()).inserted {
            list.append(t)
            suite.set(encodeStringList(list), forKey: PrefsKeys.cardioPickerExtras)
        }
    }

    static func saveCardioCustom(_ type: String) {
        let t = type.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        var list = cardioCustomTypes()
        if !list.contains(where: { $0.caseInsensitiveCompare(t) == .orderedSame }) {
            list.append(t)
            suite.set(encodeStringList(list), forKey: PrefsKeys.customCardioTypes)
        }
    }

    static func deleteCardioCustom(_ type: String) {
        let list = cardioCustomTypes().filter { $0.caseInsensitiveCompare(type) != .orderedSame }
        suite.set(encodeStringList(list), forKey: PrefsKeys.customCardioTypes)
    }

    static func updateCardioCustom(old: String, new: String) {
        let n = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return }
        var list = cardioCustomTypes()
        if let i = list.firstIndex(where: { $0.caseInsensitiveCompare(old) == .orderedSame }) {
            list[i] = n
            suite.set(encodeStringList(Array(Set(list))), forKey: PrefsKeys.customCardioTypes)
        }
    }

    static func deleteCardioPickerExtra(_ type: String) {
        let list = cardioPickerExtras().filter { $0.caseInsensitiveCompare(type) != .orderedSame }
        suite.set(encodeStringList(list), forKey: PrefsKeys.cardioPickerExtras)
    }

    static func updateCardioPickerExtra(old: String, new: String) {
        let n = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return }
        var list = cardioPickerExtras()
        if let i = list.firstIndex(where: { $0.caseInsensitiveCompare(old) == .orderedSame }) {
            list[i] = n
            suite.set(encodeStringList(list.uniquedCaseInsensitive()), forKey: PrefsKeys.cardioPickerExtras)
        }
    }

    // MARK: - Stretch

    static func builtInStretchTypesOrdered(catalog: StretchTypesCatalog) -> [String] {
        catalog.builtInStretchTypeLabelsOrdered(fallbackArray: defaultStretchTypesFromAndroid)
    }

    static func stretchCustomTypes() -> [String] {
        decodeStringList(suite.string(forKey: PrefsKeys.customStretchTypes))
    }

    static func stretchPickerExtras() -> [String] {
        decodeStringList(suite.string(forKey: PrefsKeys.stretchPickerExtras)).uniquedCaseInsensitive()
    }

    static func allStretchTypes(catalog: StretchTypesCatalog) -> [String] {
        (builtInStretchTypesOrdered(catalog: catalog) + stretchCustomTypes() + stretchPickerExtras()).uniquedCaseInsensitive()
    }

    static func saveStretchPickerExtra(_ type: String, aboutNote: String = "") {
        let t = type.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        var list = stretchPickerExtras()
        if !list.contains(where: { $0.caseInsensitiveCompare(t) == .orderedSame }) {
            list.append(t)
            suite.set(encodeStringList(list), forKey: PrefsKeys.stretchPickerExtras)
        }
        if !aboutNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            setStretchTypeAboutNote(type: t, note: aboutNote)
        }
    }

    static func saveStretchCustom(_ type: String, aboutNote: String = "") {
        let t = type.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        var list = stretchCustomTypes()
        if !list.contains(where: { $0.caseInsensitiveCompare(t) == .orderedSame }) {
            list.append(t)
            suite.set(encodeStringList(list), forKey: PrefsKeys.customStretchTypes)
        }
        if !aboutNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            setStretchTypeAboutNote(type: t, note: aboutNote)
        }
    }

    static func deleteStretchCustom(_ type: String) {
        let list = stretchCustomTypes().filter { $0.caseInsensitiveCompare(type) != .orderedSame }
        suite.set(encodeStringList(list), forKey: PrefsKeys.customStretchTypes)
        removeStretchAboutKey(type)
    }

    static func updateStretchCustom(old: String, new: String) {
        let n = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return }
        var list = stretchCustomTypes()
        if let i = list.firstIndex(where: { $0.caseInsensitiveCompare(old) == .orderedSame }) {
            list[i] = n
            suite.set(encodeStringList(list.uniquedCaseInsensitive()), forKey: PrefsKeys.customStretchTypes)
            renameStretchAboutKey(old: old, new: n)
        }
    }

    static func deleteStretchPickerExtra(_ type: String) {
        let list = stretchPickerExtras().filter { $0.caseInsensitiveCompare(type) != .orderedSame }
        suite.set(encodeStringList(list), forKey: PrefsKeys.stretchPickerExtras)
        removeStretchAboutKey(type)
    }

    static func updateStretchPickerExtra(old: String, new: String) {
        let n = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return }
        var list = stretchPickerExtras()
        if let i = list.firstIndex(where: { $0.caseInsensitiveCompare(old) == .orderedSame }) {
            list[i] = n
            suite.set(encodeStringList(list.uniquedCaseInsensitive()), forKey: PrefsKeys.stretchPickerExtras)
            renameStretchAboutKey(old: old, new: n)
        }
    }

    private static func loadAboutMap() -> [String: String] {
        guard let s = suite.string(forKey: PrefsKeys.stretchTypeAboutNotes),
              let data = s.data(using: .utf8),
              let obj = try? JSONDecoder().decode([String: String].self, from: data)
        else { return [:] }
        return obj
    }

    private static func saveAboutMap(_ map: [String: String]) {
        if map.isEmpty {
            suite.removeObject(forKey: PrefsKeys.stretchTypeAboutNotes)
            return
        }
        if let data = try? JSONEncoder().encode(map) {
            suite.set(String(data: data, encoding: .utf8), forKey: PrefsKeys.stretchTypeAboutNotes)
        }
    }

    static func stretchAboutNote(for typeName: String) -> String? {
        let m = loadAboutMap()
        if let v = m[typeName], !v.isEmpty { return v }
        if let k = m.keys.first(where: { $0.caseInsensitiveCompare(typeName) == .orderedSame }) {
            return m[k]
        }
        return nil
    }

    static func setStretchTypeAboutNote(type: String, note: String) {
        let name = type.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        var m = loadAboutMap()
        m.keys.filter { $0.caseInsensitiveCompare(name) == .orderedSame && $0 != name }.forEach { m.removeValue(forKey: $0) }
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            if let k = m.keys.first(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
                m.removeValue(forKey: k)
            }
        } else {
            m[name] = trimmed
        }
        saveAboutMap(m)
    }

    private static func renameStretchAboutKey(old: String, new: String) {
        var m = loadAboutMap()
        guard let k = m.keys.first(where: { $0 == old || $0.caseInsensitiveCompare(old) == .orderedSame }),
              let v = m.removeValue(forKey: k)
        else { return }
        m[new.trimmingCharacters(in: .whitespacesAndNewlines)] = v
        saveAboutMap(m)
    }

    private static func removeStretchAboutKey(_ typeName: String) {
        var m = loadAboutMap()
        if let k = m.keys.first(where: { $0 == typeName || $0.caseInsensitiveCompare(typeName) == .orderedSame }) {
            m.removeValue(forKey: k)
        }
        saveAboutMap(m)
    }

    static func clearAll() {
        [
            PrefsKeys.customCardioTypes, PrefsKeys.cardioPickerExtras,
            PrefsKeys.customStretchTypes, PrefsKeys.stretchPickerExtras,
            PrefsKeys.stretchTypeAboutNotes,
        ].forEach { suite.removeObject(forKey: $0) }
    }
}

private extension [String] {
    func uniquedCaseInsensitive() -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for s in self {
            let k = s.lowercased()
            if seen.insert(k).inserted { out.append(s) }
        }
        return out
    }
}
