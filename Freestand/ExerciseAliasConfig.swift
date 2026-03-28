//
//  ExerciseAliasConfig.swift
//  Freestand
//
//  Port of Android ExerciseNameAliasConfig (exercise_name_aliases.json).
//

import Foundation

// MARK: - DTOs (explicit nonisolated Decodable for Swift 6 + default MainActor module isolation)

struct ExerciseAliasFileDTO: Decodable, Sendable {
    var typoReplacements: [TypoReplacementDTO]
    var aliasGroups: [AliasGroupDTO]
    var fuzzyBlockedPairs: [[String]]

    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        typoReplacements = try c.decodeIfPresent([TypoReplacementDTO].self, forKey: .typoReplacements) ?? []
        aliasGroups = try c.decodeIfPresent([AliasGroupDTO].self, forKey: .aliasGroups) ?? []
        fuzzyBlockedPairs = try c.decodeIfPresent([[String]].self, forKey: .fuzzyBlockedPairs) ?? []
    }

    enum CodingKeys: String, CodingKey {
        case typoReplacements
        case aliasGroups
        case fuzzyBlockedPairs
    }
}

struct TypoReplacementDTO: Decodable, Sendable {
    var from: String
    var to: String

    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        from = try c.decode(String.self, forKey: .from)
        to = try c.decode(String.self, forKey: .to)
    }

    enum CodingKeys: String, CodingKey {
        case from
        case to
    }
}

struct AliasGroupDTO: Decodable, Sendable {
    var canonical: String
    var aliases: [String]

    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        canonical = try c.decode(String.self, forKey: .canonical)
        aliases = try c.decodeIfPresent([String].self, forKey: .aliases) ?? []
    }

    enum CodingKeys: String, CodingKey {
        case canonical
        case aliases
    }
}

/// Immutable, shareable config (safe across actors).
final class ExerciseAliasConfig: @unchecked Sendable {
    private let typoReplacements: [(String, String)]
    private let memberToGroupId: [String: String]
    private let groupIdToCanonicalDisplay: [String: String]
    private let fuzzyBlocked: Set<String>

    /// Same rules as `FreestandFormatting.normalizeExerciseNameForDedup` (kept local to avoid cross-type actor isolation).
    private nonisolated static func normalizeNameForDedup(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
    }

    private nonisolated static func fuzzyPairKey(_ a: String, _ b: String) -> String {
        let first = min(a, b)
        let second = max(a, b)
        return "\u{1e}\(first)\u{1e}\(second)"
    }

    /// `stringByReplacingMatches(withTemplate:)` treats `\` and `$` specially; escape for literal replacement text.
    private nonisolated static func escapedReplacementTemplate(_ literal: String) -> String {
        literal
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "$", with: "\\$")
    }

    private nonisolated static func applyTypoList(_ typos: [(String, String)], input: String) -> String {
        var x = input
        for (from, replacement) in typos {
            if from.isEmpty { continue }
            let pattern = "\\b\(NSRegularExpression.escapedPattern(for: from))\\b"
            guard let re = try? NSRegularExpression(pattern: pattern, options: []) else { continue }
            let range = NSRange(location: 0, length: x.utf16.count)
            let template = escapedReplacementTemplate(replacement)
            x = re.stringByReplacingMatches(in: x, options: [], range: range, withTemplate: template)
        }
        return x.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    nonisolated init(
        typoReplacements: [(String, String)],
        memberToGroupId: [String: String],
        groupIdToCanonicalDisplay: [String: String],
        fuzzyBlocked: Set<String>
    ) {
        self.typoReplacements = typoReplacements
        self.memberToGroupId = memberToGroupId
        self.groupIdToCanonicalDisplay = groupIdToCanonicalDisplay
        self.fuzzyBlocked = fuzzyBlocked
    }

    nonisolated func comparisonKey(displayName: String) -> String {
        let gk = groupKeyRaw(displayName)
        return memberToGroupId[gk] ?? gk
    }

    nonisolated func preferredCanonicalDisplayIfKnown(displayName: String) -> String? {
        let gk = groupKeyRaw(displayName)
        guard let id = memberToGroupId[gk] else { return nil }
        return groupIdToCanonicalDisplay[id]
    }

    nonisolated func isFuzzyBlocked(displayA: String, displayB: String) -> Bool {
        let ka = comparisonKey(displayName: displayA)
        let kb = comparisonKey(displayName: displayB)
        return fuzzyBlocked.contains(Self.fuzzyPairKey(ka, kb))
    }

    nonisolated private func groupKeyRaw(_ s: String) -> String {
        var x = Self.normalizeNameForDedup(s)
        x = x.replacingOccurrences(of: "-", with: " ")
        x = x.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        x = Self.applyTypoList(typoReplacements, input: x)
        return x
    }

    nonisolated static func load(fromBundle bundle: Bundle = .main) -> ExerciseAliasConfig {
        guard let url = bundle.url(forResource: "exercise_name_aliases", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let dto = try? JSONDecoder().decode(ExerciseAliasFileDTO.self, from: data)
        else {
            return ExerciseAliasConfig(
                typoReplacements: [],
                memberToGroupId: [:],
                groupIdToCanonicalDisplay: [:],
                fuzzyBlocked: []
            )
        }

        let typos = dto.typoReplacements
            .map { ($0.from.lowercased().trimmingCharacters(in: .whitespacesAndNewlines), $0.to.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)) }
            .sorted { $0.0.count > $1.0.count }

        var memberToGroupId: [String: String] = [:]
        var groupIdToCanonical: [String: String] = [:]

        func groupKeyNoAlias(raw: String) -> String {
            var x = Self.normalizeNameForDedup(raw)
            x = x.replacingOccurrences(of: "-", with: " ")
            x = x.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return Self.applyTypoList(typos, input: x)
        }

        for group in dto.aliasGroups {
            let canonical = group.canonical.trimmingCharacters(in: .whitespacesAndNewlines)
            if canonical.isEmpty { continue }
            let id = groupKeyNoAlias(raw: canonical)
            groupIdToCanonical[id] = canonical
            let terms = [canonical] + group.aliases.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            for term in terms {
                memberToGroupId[groupKeyNoAlias(raw: term)] = id
            }
        }

        var blocked = Set<String>()
        for pair in dto.fuzzyBlockedPairs where pair.count >= 2 {
            let a = groupKeyNoAlias(raw: pair[0])
            let b = groupKeyNoAlias(raw: pair[1])
            blocked.insert(Self.fuzzyPairKey(a, b))
        }

        return ExerciseAliasConfig(
            typoReplacements: typos,
            memberToGroupId: memberToGroupId,
            groupIdToCanonicalDisplay: groupIdToCanonical,
            fuzzyBlocked: blocked
        )
    }
}

enum ExerciseAliasRegistry {
    nonisolated static let shared: ExerciseAliasConfig = ExerciseAliasConfig.load()
}
