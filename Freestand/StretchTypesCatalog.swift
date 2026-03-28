//
//  StretchTypesCatalog.swift
//  Freestand
//

import Foundation

struct StretchTypeEntry: Codable, Hashable {
    var name: String
    var description: String
    var exampleMovements: [String] = []
    var sourceNote: String?
}

struct StretchTypesResponse: Codable {
    var types: [StretchTypeEntry] = []
    var globalSource: String?
}

final class StretchTypesCatalog {
    static let shared = StretchTypesCatalog()

    private let response: StretchTypesResponse

    init(bundle: Bundle = .main) {
        if let url = bundle.url(forResource: "stretch_types", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let r = try? JSONDecoder().decode(StretchTypesResponse.self, from: data) {
            response = r
        } else {
            response = StretchTypesResponse()
        }
    }

    func builtInStretchTypeLabelsOrdered(fallbackArray: [String]) -> [String] {
        let fromJson = response.types.map { $0.name.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        var byLower: [String: String] = [:]
        for n in fromJson {
            byLower[n.lowercased(), default: n] = n
        }
        for n in fallbackArray {
            let t = n.trimmingCharacters(in: .whitespacesAndNewlines)
            if t.isEmpty { continue }
            byLower[t.lowercased(), default: t] = t
        }
        var ordered: [String] = []
        var used = Set<String>()
        for n in fromJson {
            let lc = n.lowercased()
            guard !used.contains(lc), let canon = byLower[lc] else { continue }
            used.insert(lc)
            ordered.append(canon)
        }
        for n in fallbackArray {
            let t = n.trimmingCharacters(in: .whitespacesAndNewlines)
            if t.isEmpty { continue }
            let lc = t.lowercased()
            guard !used.contains(lc), let canon = byLower[lc] else { continue }
            used.insert(lc)
            ordered.append(canon)
        }
        return ordered
    }

    func findByName(_ name: String?) -> StretchTypeEntry? {
        guard let name, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return response.types.first { $0.name.caseInsensitiveCompare(n) == .orderedSame }
    }

    func exampleMovements(forTypeLabel typeLabel: String?) -> [String] {
        guard let typeLabel, !typeLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        return findByName(typeLabel)?.exampleMovements
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty } ?? []
    }
}

enum StretchSessionTypeBucket {
    static let other = "__other__"

    static func orderedKeysIncludingOther(catalog: StretchTypesCatalog) -> [String] {
        let defaults = FreestandPreferences.builtInStretchTypesOrdered(catalog: catalog)
        let defaultLc = Set(defaults.map { $0.lowercased() })
        let extras = prefsStretchLabelsNotInDefaults(catalog: catalog, defaultLc: defaultLc)
        return defaults + extras + [other]
    }

    static func canonicalTypeOrOther(stretchType: String?, catalog: StretchTypesCatalog) -> String {
        let t = stretchType?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if t.isEmpty { return other }
        if let m = FreestandPreferences.builtInStretchTypesOrdered(catalog: catalog).first(where: { $0.caseInsensitiveCompare(t) == .orderedSame }) {
            return m
        }
        for label in FreestandPreferences.stretchCustomTypes() + FreestandPreferences.stretchPickerExtras() {
            if label.caseInsensitiveCompare(t) == .orderedSame {
                return label.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return other
    }

    static func label(for key: String) -> String {
        key == other ? "Other / unspecified" : key
    }

    private static func prefsStretchLabelsNotInDefaults(catalog: StretchTypesCatalog, defaultLc: Set<String>) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for raw in FreestandPreferences.stretchCustomTypes() + FreestandPreferences.stretchPickerExtras() {
            let label = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if label.isEmpty { continue }
            if defaultLc.contains(label.lowercased()) { continue }
            if seen.insert(label.lowercased()).inserted { out.append(label) }
        }
        return out
    }
}
