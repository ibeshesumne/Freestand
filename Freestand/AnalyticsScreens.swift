//
//  AnalyticsScreens.swift
//  Freestand
//

import SwiftData
import SwiftUI

struct SummaryStatisticsView: View {
    @Query private var exercises: [ExerciseLog]
    @Query private var cardio: [CardioLog]
    @Query private var stretches: [StretchLog]
    @Query private var cold: [ColdBathLog]
    @Query private var theories: [TheoryEntry]

    var body: some View {
        List {
            NavigationLink {
                StrengthLogListView()
            } label: {
                LabeledContent("Strength sets", value: "\(exercises.count)")
            }
            NavigationLink {
                CardioLogListView()
            } label: {
                LabeledContent("Cardio sessions", value: "\(cardio.count)")
            }
            NavigationLink {
                StretchLogListView()
            } label: {
                LabeledContent("Stretch sessions", value: "\(stretches.count)")
            }
            NavigationLink {
                ColdBathLogListView()
            } label: {
                LabeledContent("Cold baths", value: "\(cold.count)")
            }
            NavigationLink {
                TheoriesOverviewView()
            } label: {
                LabeledContent("Theories", value: "\(theories.count)")
            }
        }
        .navigationTitle("Summary statistics")
    }
}

struct DailyActivityView: View {
    @Query private var exercises: [ExerciseLog]
    @Query private var cardio: [CardioLog]
    @Query private var stretches: [StretchLog]
    @Query private var cold: [ColdBathLog]

    private var rows: [DailyActivityRow] {
        FreestandAnalytics.buildDailyActivityRows(
            exercises: exercises,
            cardio: cardio,
            stretches: stretches,
            coldBaths: cold
        )
    }

    var body: some View {
        List {
            if rows.isEmpty {
                ContentUnavailableView(
                    "No activity",
                    systemImage: "calendar.badge.clock",
                    description: Text("Log strength, cardio, stretch, or cold bath data.")
                )
            } else {
                ForEach(rows, id: \.dateKey) { row in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(FreestandFormatting.formatDateKeyLong(row.dateKey)).font(.headline)
                        Text(
                            "Lift: \(row.volumeKg > 0 ? FreestandAnalytics.formatVolumeKg(row.volumeKg) : "—") · Cardio: \(row.cardioMinutes > 0 ? "\(row.cardioMinutes) min" : "—") · Stretch: \(row.stretchMinutes > 0 ? "\(row.stretchMinutes) min" : "—") · Cold: \(row.coldMinutes > 0 ? "\(row.coldMinutes) min" : "—")"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Daily activity")
    }
}

struct DailySessionLoadView: View {
    @Query private var exercises: [ExerciseLog]

    private var summaries: [DailySessionLoadSummary] {
        FreestandAnalytics.buildDailySessionLoadSummaries(exercises: exercises)
    }

    var body: some View {
        List {
            if summaries.isEmpty {
                ContentUnavailableView(
                    "No load data",
                    systemImage: "scalemass",
                    description: Text("Log strength sets with dates.")
                )
            } else {
                ForEach(summaries, id: \.dateKey) { s in
                    NavigationLink {
                        DailySessionLoadDetailView(dateKey: s.dateKey)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(FreestandFormatting.formatDateKeyLong(s.dateKey))
                            Text("\(FreestandAnalytics.formatVolumeKg(s.totalLoadKg)) · \(s.distinctExerciseCount) exercises")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Daily session load")
    }
}

struct DailySessionLoadDetailView: View {
    let dateKey: String
    @Query private var exercises: [ExerciseLog]

    private var rows: [ExerciseLog] {
        exercises.filter {
            FreestandFormatting.exerciseDateKey(originalTimestamp: $0.originalTimestamp) == dateKey
        }
        .sorted { ($0.originalTimestamp ?? 0) > ($1.originalTimestamp ?? 0) }
    }

    var body: some View {
        List {
            ForEach(rows, id: \.id) { e in
                NavigationLink {
                    ExerciseEditView(exerciseId: e.id)
                } label: {
                    VStack(alignment: .leading) {
                        Text(e.exercisename ?? "—")
                        Text("\(e.setCount ?? 1)×\(e.rep ?? 0) · \(FreestandFormatting.displayLoad(kg: e.loadKg, unit: e.unit))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(FreestandFormatting.formatDateKeyAbbreviated(dateKey))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DailyStretchDurationView: View {
    @Query private var stretches: [StretchLog]
    private var summaries: [DailyStretchDurationSummary] {
        FreestandAnalytics.buildDailyStretchDurationSummaries(stretches: stretches)
    }

    var body: some View {
        List {
            if summaries.isEmpty {
                ContentUnavailableView(
                    "No stretch durations",
                    systemImage: "figure.flexibility",
                    description: Text("Log stretch sessions with duration.")
                )
            } else {
                ForEach(summaries, id: \.dateKey) { s in
                    NavigationLink {
                        DailyStretchDurationDetailView(dateKey: s.dateKey)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(FreestandFormatting.formatDateKeyLong(s.dateKey))
                            Text("\(FreestandFormatting.formatDurationHMS(s.totalSeconds)) · \(s.sessionCount) sessions")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Stretch by day")
    }
}

struct DailyStretchDurationDetailView: View {
    let dateKey: String
    @Query private var stretches: [StretchLog]

    private var rows: [StretchLog] {
        stretches.filter { FreestandAnalytics.stretchSessionDateKey($0) == dateKey }
            .sorted { ($0.sessionDate ?? $0.originalTimestamp ?? 0) > ($1.sessionDate ?? $1.originalTimestamp ?? 0) }
    }

    var body: some View {
        List {
            ForEach(rows, id: \.id) { s in
                NavigationLink {
                    StretchEditView(stretchId: s.id, presetStretchTypeKey: nil)
                } label: {
                    Text("\(s.stretchName ?? s.stretchType ?? "—") · \(FreestandFormatting.formatDurationHMS(s.recordedDurationSeconds ?? 0))")
                }
            }
        }
        .navigationTitle(FreestandFormatting.formatDateKeyAbbreviated(dateKey))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DailyCardioDurationView: View {
    @Query private var cardio: [CardioLog]
    private var summaries: [DailyCardioDurationSummary] {
        FreestandAnalytics.buildDailyCardioDurationSummaries(cardio: cardio)
    }

    var body: some View {
        List {
            if summaries.isEmpty {
                ContentUnavailableView(
                    "No cardio durations",
                    systemImage: "figure.run",
                    description: Text("Log cardio with duration.")
                )
            } else {
                ForEach(summaries, id: \.dateKey) { s in
                    NavigationLink {
                        DailyCardioDurationDetailView(dateKey: s.dateKey)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(FreestandFormatting.formatDateKeyLong(s.dateKey))
                            Text("\(FreestandFormatting.formatDurationHMS(s.totalSeconds)) · \(s.sessionCount) sessions")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Cardio by day")
    }
}

struct DailyCardioDurationDetailView: View {
    let dateKey: String
    @Query private var cardio: [CardioLog]

    private var rows: [CardioLog] {
        cardio.filter { FreestandAnalytics.cardioSessionDateKey($0) == dateKey }
            .sorted { ($0.exerciseDate ?? $0.originalTimestamp ?? 0) > ($1.exerciseDate ?? $1.originalTimestamp ?? 0) }
    }

    var body: some View {
        List {
            ForEach(rows, id: \.id) { c in
                NavigationLink {
                    CardioEditView(cardioId: c.id)
                } label: {
                    Text("\(c.exerciseType ?? "—") · \(FreestandFormatting.formatDurationHMS(c.recordedDurationSeconds ?? 0))")
                }
            }
        }
        .navigationTitle(FreestandFormatting.formatDateKeyAbbreviated(dateKey))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DailyColdBathDurationView: View {
    @Query private var items: [ColdBathLog]
    private var summaries: [DailyColdBathDurationSummary] {
        FreestandAnalytics.buildDailyColdBathDurationSummaries(sessions: items)
    }

    var body: some View {
        List {
            if summaries.isEmpty {
                ContentUnavailableView(
                    "No cold bath data",
                    systemImage: "snowflake",
                    description: Text("Log cold bath sessions.")
                )
            } else {
                ForEach(summaries, id: \.dateKey) { s in
                    NavigationLink {
                        DailyColdBathDurationDetailView(dateKey: s.dateKey)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(FreestandFormatting.formatDateKeyLong(s.dateKey))
                            Text("\(FreestandFormatting.formatDurationHMS(s.totalSeconds)) · \(s.sessionCount) sessions")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Cold bath by day")
    }
}

struct DailyColdBathDurationDetailView: View {
    let dateKey: String
    @Query private var items: [ColdBathLog]

    private var rows: [ColdBathLog] {
        items.filter { FreestandAnalytics.coldBathSessionDateKey($0) == dateKey }
            .sorted { ($0.sessionDate ?? $0.originalTimestamp ?? 0) > ($1.sessionDate ?? $1.originalTimestamp ?? 0) }
    }

    var body: some View {
        List {
            ForEach(rows, id: \.id) { b in
                NavigationLink {
                    ColdBathEditView(sessionId: b.id)
                } label: {
                    Text("\(b.location ?? "—") · \(FreestandFormatting.formatDurationHMS(b.recordedDurationSeconds ?? 0))")
                }
            }
        }
        .navigationTitle(FreestandFormatting.formatDateKeyAbbreviated(dateKey))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct StretchOverviewView: View {
    @Query private var stretches: [StretchLog]
    private let catalog = StretchTypesCatalog.shared

    private var bucketCounts: [(key: String, count: Int)] {
        let keys = StretchSessionTypeBucket.orderedKeysIncludingOther(catalog: catalog)
        var counts: [String: Int] = [:]
        for k in keys { counts[k] = 0 }
        for s in stretches {
            let k = StretchSessionTypeBucket.canonicalTypeOrOther(stretchType: s.stretchType, catalog: catalog)
            counts[k, default: 0] += 1
        }
        return keys.compactMap { k in
            let c = counts[k] ?? 0
            return c > 0 ? (k, c) : nil
        }
    }

    var body: some View {
        List {
            if bucketCounts.isEmpty {
                ContentUnavailableView(
                    "No stretches",
                    systemImage: "figure.flexibility",
                    description: Text("Nothing to summarize yet.")
                )
            } else {
                ForEach(bucketCounts, id: \.key) { item in
                    NavigationLink {
                        StretchListByTypeView(bucketKey: item.key)
                    } label: {
                        HStack {
                            Text(StretchSessionTypeBucket.label(for: item.key))
                            Spacer()
                            Text("\(item.count)").foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Stretch summary")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    StretchEditView(stretchId: nil, presetStretchTypeKey: nil)
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }
}

struct StretchListByTypeView: View {
    let bucketKey: String
    @Query private var stretches: [StretchLog]
    private let catalog = StretchTypesCatalog.shared

    private var rows: [StretchLog] {
        stretches
            .filter { StretchSessionTypeBucket.canonicalTypeOrOther(stretchType: $0.stretchType, catalog: catalog) == bucketKey }
            .sorted { ($0.sessionDate ?? $0.originalTimestamp ?? 0) > ($1.sessionDate ?? $1.originalTimestamp ?? 0) }
    }

    var body: some View {
        List {
            ForEach(rows, id: \.id) { s in
                NavigationLink {
                    StretchEditView(stretchId: s.id, presetStretchTypeKey: nil)
                } label: {
                    VStack(alignment: .leading) {
                        Text(s.stretchName ?? s.stretchType ?? "—")
                        Text(FreestandFormatting.formatListDateMillis(FreestandFormatting.displayTimestampStretch(s)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(StretchSessionTypeBucket.label(for: bucketKey))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    StretchEditView(stretchId: nil, presetStretchTypeKey: bucketKey == StretchSessionTypeBucket.other ? StretchSessionTypeBucket.other : bucketKey)
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }
}

struct UserExerciseDetailsView: View {
    @Query private var exercises: [ExerciseLog]
    private var sorted: [ExerciseLog] {
        exercises.sorted { ($0.originalTimestamp ?? 0) < ($1.originalTimestamp ?? 0) }
    }

    private var map: [String: String] {
        MuscleGroupMatcher.createMovementsMap(from: MovementCatalog.loadMovements())
    }

    var body: some View {
        List {
            ForEach(sorted, id: \.id) { e in
                let name = e.exercisename ?? "—"
                let mg = MuscleGroupMatcher.findBestMuscleGroupMatch(
                    exerciseName: name.lowercased(),
                    movementsMap: map
                )
                VStack(alignment: .leading, spacing: 4) {
                    Text(name).font(.headline)
                    Text(
                        "Date: \(FreestandFormatting.formatListDateMillis(FreestandFormatting.displayTimestampExercise(e))) · Group: \(mg) · Set \(e.setCount.map(String.init) ?? "—") · Rep \(e.rep.map(String.init) ?? "—") · \(FreestandFormatting.displayLoad(kg: e.loadKg, unit: e.unit))"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("User exercise details")
    }
}

struct UserExerciseCountView: View {
    @Query private var exercises: [ExerciseLog]

    private var counts: [(name: String, count: Int)] {
        let g = Dictionary(grouping: exercises.compactMap { $0.exercisename?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }, by: { $0 })
        return g.map { ($0.key, $0.value.count) }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        List {
            ForEach(counts, id: \.name) { row in
                LabeledContent(row.name, value: "\(row.count)")
            }
        }
        .navigationTitle("User exercise count")
    }
}

struct DurationTotalsView: View {
    @Query private var exercises: [ExerciseLog]
    @Query private var cardio: [CardioLog]
    @Query private var stretches: [StretchLog]
    @Query private var cold: [ColdBathLog]

    private var summaries: [DurationDailySummary] {
        let activity = FreestandAnalytics.buildDailyActivityRows(
            exercises: exercises,
            cardio: cardio,
            stretches: stretches,
            coldBaths: cold
        )
        return FreestandAnalytics.buildDurationDailySummaries(rows: activity)
    }

    var body: some View {
        List {
            if summaries.isEmpty {
                ContentUnavailableView(
                    "No duration totals",
                    systemImage: "timer",
                    description: Text("Log timed cardio, stretch, or cold bath sessions.")
                )
            } else {
                Section {
                    let cSec = cardio.reduce(Int64(0)) { $0 + max($1.recordedDurationSeconds ?? 0, 0) }
                    let sSec = stretches.reduce(Int64(0)) { $0 + max($1.recordedDurationSeconds ?? 0, 0) }
                    let bSec = cold.reduce(Int64(0)) { $0 + max($1.recordedDurationSeconds ?? 0, 0) }
                    Text("All-time: cardio \(FreestandFormatting.formatDurationHMS(cSec)) · stretch \(FreestandFormatting.formatDurationHMS(sSec)) · cold \(FreestandFormatting.formatDurationHMS(bSec))")
                        .font(.subheadline)
                }
                ForEach(summaries, id: \.dateKey) { s in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(FreestandFormatting.formatDateKeyLong(s.dateKey)).font(.headline)
                        Text(durationBreakdownLine(s))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Duration totals")
    }

    private func durationBreakdownLine(_ s: DurationDailySummary) -> String {
        var parts: [String] = []
        if s.cardioMinutes > 0 { parts.append("Cardio \(s.cardioMinutes) min") }
        if s.stretchMinutes > 0 { parts.append("Stretch \(s.stretchMinutes) min") }
        if s.coldMinutes > 0 { parts.append("Cold \(s.coldMinutes) min") }
        return parts.isEmpty ? "—" : parts.joined(separator: " · ")
    }
}

struct AnalysisRootView: View {
    var body: some View {
        List {
            Section("From log") {
                analysisRow("Summary statistics", "Counts for each log type", SummaryStatisticsView())
                analysisRow("Daily activity", "Per-day lift volume and duration minutes", DailyActivityView())
                analysisRow("Daily session load", "Strength volume by calendar day", DailySessionLoadView())
                analysisRow("Daily cardio duration", "Total cardio time by day", DailyCardioDurationView())
                analysisRow("Daily stretch duration", "Total stretch time by day", DailyStretchDurationView())
                analysisRow("Daily cold bath duration", "Total cold bath time by day", DailyColdBathDurationView())
                analysisRow("Stretch summary", "Sessions grouped by stretch type", StretchOverviewView())
                analysisRow("User exercise details", "Each logged set with muscle group guess", UserExerciseDetailsView())
                analysisRow("User exercise count", "How many sets per exercise name", UserExerciseCountView())
                analysisRow("Duration totals", "Cardio / stretch / cold minutes by day", DurationTotalsView())
            }
        }
        .navigationTitle("Statistics")
    }

    private func analysisRow<V: View>(_ title: String, _ subtitle: String, _ dest: V) -> some View {
        NavigationLink {
            dest
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
