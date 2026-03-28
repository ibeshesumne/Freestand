//
//  MainRootView.swift
//  Freestand
//

import SwiftUI

enum SidebarItem: String, CaseIterable, Identifiable, Hashable {
    case home
    case analysis
    case cardio
    case coldBath
    case exercises
    case stretch
    case theories
    case search
    case admin

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .analysis: return "Statistics"
        case .cardio: return "Cardio"
        case .coldBath: return "Cold bath"
        case .exercises: return "Exercises"
        case .stretch: return "Stretch"
        case .theories: return "Theories"
        case .search: return "Search exercises"
        case .admin: return "Admin"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house"
        case .analysis: return "chart.bar"
        case .cardio: return "figure.run"
        case .coldBath: return "snowflake"
        case .exercises: return "dumbbell"
        case .stretch: return "figure.flexibility"
        case .theories: return "book"
        case .search: return "magnifyingglass"
        case .admin: return "gearshape"
        }
    }
}

struct MainRootView: View {
    @State private var selection: SidebarItem? = .home

    var body: some View {
        NavigationSplitView {
            List(SidebarItem.allCases, id: \.self, selection: $selection) { item in
                Label(item.title, systemImage: item.systemImage)
                    .tag(Optional(item))
            }
            .navigationTitle("Free Stand")
        } detail: {
            NavigationStack {
                switch selection ?? .home {
                case .home:
                    HomeView()
                        .toolbar(content: addOptionsToolbar)
                case .analysis:
                    AnalysisRootView()
                        .toolbar(content: addOptionsToolbar)
                case .cardio:
                    CardioLogListView()
                case .coldBath:
                    ColdBathLogListView()
                case .exercises:
                    StrengthLogListView()
                case .stretch:
                    StretchLogListView()
                case .theories:
                    TheoriesOverviewView()
                        .toolbar(content: addTheoriesToolbar)
                case .search:
                    SearchExercisesView()
                case .admin:
                    AdminView()
                }
            }
        }
    }

    private func addOptionsToolbar() -> some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu {
                NavigationLink("Add exercise") { ExerciseEditView(exerciseId: nil) }
                NavigationLink("Add cardio") { CardioEditView(cardioId: nil) }
                NavigationLink("Add cold bath") { ColdBathEditView(sessionId: nil) }
                NavigationLink("Add stretch") { StretchEditView(stretchId: nil, presetStretchTypeKey: nil) }
                NavigationLink("Add theory") { TheoryInputView(theoryId: nil) }
                NavigationLink("Search exercises") { SearchExercisesView() }
            } label: {
                Label("Add", systemImage: "plus")
            }
        }
    }

    private func addTheoriesToolbar() -> some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu {
                NavigationLink("Add theory") { TheoryInputView(theoryId: nil) }
                NavigationLink("Add exercise") { ExerciseEditView(exerciseId: nil) }
                NavigationLink("Add stretch") { StretchEditView(stretchId: nil, presetStretchTypeKey: nil) }
            } label: {
                Label("Add", systemImage: "plus")
            }
        }
    }
}
