//
//  FreestandApp.swift
//  Freestand
//

import SwiftData
import SwiftUI

@main
struct FreestandApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            ExerciseLog.self,
            CardioLog.self,
            StretchLog.self,
            ColdBathLog.self,
            TheoryEntry.self,
            TheoryVersionEntry.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    let context = sharedModelContainer.mainContext
                    try? BundledTheoriesSeeder.seedIfMissing(context: context)
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
