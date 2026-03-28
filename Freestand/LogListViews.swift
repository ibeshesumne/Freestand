//
//  LogListViews.swift
//  Freestand
//

import SwiftData
import SwiftUI

enum StatDetailKind: String {
    case strength
    case cardio
    case stretch
    case cold
}

struct StrengthLogListView: View {
    @Query private var exercises: [ExerciseLog]

    private var sorted: [ExerciseLog] {
        exercises.sorted { ($0.originalTimestamp ?? 0) > ($1.originalTimestamp ?? 0) }
    }

    var body: some View {
        List {
            let rows = sorted.filter {
                !($0.exercisename ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                    FreestandFormatting.exerciseDateKey(originalTimestamp: $0.originalTimestamp) != nil
            }
            if rows.isEmpty {
                ContentUnavailableView(
                    "No exercises",
                    systemImage: "dumbbell",
                    description: Text("Log a set from the + menu.")
                )
            } else {
                ForEach(rows, id: \.id) { e in
                    let dk = FreestandFormatting.exerciseDateKey(originalTimestamp: e.originalTimestamp)!
                    let setCount = max(e.setCount ?? 1, 1)
                    NavigationLink {
                        ExerciseEditView(exerciseId: e.id)
                    } label: {
                        StatRowFiveColumn(
                            c1: FreestandFormatting.formatDateKeyAbbreviated(dk),
                            c2: e.exercisename ?? "",
                            c3: String(setCount),
                            c4: String(e.rep ?? 0),
                            c5: FreestandFormatting.displayLoad(kg: e.loadKg, unit: e.unit)
                        )
                    }
                }
            }
        }
        .navigationTitle("Exercises")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    ExerciseEditView(exerciseId: nil)
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }
}

struct CardioLogListView: View {
    @Query private var items: [CardioLog]

    private var sorted: [CardioLog] {
        items.sorted {
            let ta = $0.exerciseDate ?? $0.originalTimestamp ?? 0
            let tb = $1.exerciseDate ?? $1.originalTimestamp ?? 0
            return ta > tb
        }
    }

    var body: some View {
        List {
            let rows = sorted.filter { FreestandFormatting.displayTimestampCardio($0) != nil }
            if rows.isEmpty {
                ContentUnavailableView(
                    "No cardio",
                    systemImage: "figure.run",
                    description: Text("Add a session from the + menu.")
                )
            } else {
                ForEach(rows, id: \.id) { c in
                    let ts = FreestandFormatting.displayTimestampCardio(c)!
                    NavigationLink {
                        CardioEditView(cardioId: c.id)
                    } label: {
                        StatRowThreeColumn(
                            c1: FreestandFormatting.formatListDateMillis(ts),
                            c2: c.exerciseType ?? "—",
                            c3: FreestandFormatting.formatDurationHMS(c.recordedDurationSeconds ?? 0)
                        )
                    }
                }
            }
        }
        .navigationTitle("Cardio")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    CardioEditView(cardioId: nil)
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }
}

struct StretchLogListView: View {
    @Query private var items: [StretchLog]

    private var sorted: [StretchLog] {
        items.sorted {
            let ta = $0.sessionDate ?? $0.originalTimestamp ?? 0
            let tb = $1.sessionDate ?? $1.originalTimestamp ?? 0
            return ta > tb
        }
    }

    var body: some View {
        List {
            let rows = sorted.filter { FreestandFormatting.displayTimestampStretch($0) != nil }
            if rows.isEmpty {
                ContentUnavailableView(
                    "No stretches",
                    systemImage: "figure.flexibility",
                    description: Text("Add a session from the + menu.")
                )
            } else {
                ForEach(rows, id: \.id) { s in
                    let ts = FreestandFormatting.displayTimestampStretch(s)!
                    NavigationLink {
                        StretchEditView(stretchId: s.id, presetStretchTypeKey: nil)
                    } label: {
                        StatRowThreeColumn(
                            c1: FreestandFormatting.formatListDateMillis(ts),
                            c2: s.stretchName ?? s.stretchType ?? "—",
                            c3: FreestandFormatting.formatDurationHMS(s.recordedDurationSeconds ?? 0)
                        )
                    }
                }
            }
        }
        .navigationTitle("Stretch")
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

struct ColdBathLogListView: View {
    @Query private var items: [ColdBathLog]

    private var sorted: [ColdBathLog] {
        items.sorted {
            let ta = $0.sessionDate ?? $0.originalTimestamp ?? 0
            let tb = $1.sessionDate ?? $1.originalTimestamp ?? 0
            return ta > tb
        }
    }

    var body: some View {
        List {
            let rows = sorted.filter { FreestandFormatting.displayTimestampCold($0) != nil }
            if rows.isEmpty {
                ContentUnavailableView(
                    "No cold baths",
                    systemImage: "snowflake",
                    description: Text("Add a session from the + menu.")
                )
            } else {
                ForEach(rows, id: \.id) { b in
                    let ts = FreestandFormatting.displayTimestampCold(b)!
                    NavigationLink {
                        ColdBathEditView(sessionId: b.id)
                    } label: {
                        StatRowThreeColumn(
                            c1: FreestandFormatting.formatListDateMillis(ts),
                            c2: b.location ?? "—",
                            c3: FreestandFormatting.formatDurationHMS(b.recordedDurationSeconds ?? 0)
                        )
                    }
                }
            }
        }
        .navigationTitle("Cold bath")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    ColdBathEditView(sessionId: nil)
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }
}

struct StatRowThreeColumn: View {
    let c1: String
    let c2: String
    let c3: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(c1).frame(maxWidth: .infinity, alignment: .leading).font(.subheadline)
            Text(c2).frame(maxWidth: .infinity, alignment: .leading).lineLimit(2)
            Text(c3).frame(alignment: .trailing).font(.subheadline).monospacedDigit()
        }
    }
}

struct StatRowFiveColumn: View {
    let c1: String
    let c2: String
    let c3: String
    let c4: String
    let c5: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(c1).frame(width: 56, alignment: .leading).font(.caption)
            Text(c2).frame(maxWidth: .infinity, alignment: .leading).lineLimit(2).font(.subheadline)
            Text(c3).frame(width: 28, alignment: .trailing).font(.caption).monospacedDigit()
            Text(c4).frame(width: 32, alignment: .trailing).font(.caption).monospacedDigit()
            Text(c5).frame(minWidth: 64, alignment: .trailing).font(.caption).monospacedDigit()
        }
    }
}

struct SummaryDetailContainerView: View {
    let kind: StatDetailKind

    var body: some View {
        Group {
            switch kind {
            case .strength: StrengthLogListView()
            case .cardio: CardioLogListView()
            case .stretch: StretchLogListView()
            case .cold: ColdBathLogListView()
            }
        }
    }
}
