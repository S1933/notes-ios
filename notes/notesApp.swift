//
//  notesApp.swift
//  notes
//
//  Created by Jean-Philippe Deis Nuel on 16/01/2026.
//

import SwiftUI
import SwiftData

@main
struct notesApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Note.self,
            ChecklistItem.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            // Development only: Try to create container, if fails (migration error), delete store and recreate
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            print("Could not create ModelContainer: \(error)")
            // Fallback: Delete and recreate
            do {
                let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!.appendingPathComponent("default.store")
                try? FileManager.default.removeItem(at: url)
                try? FileManager.default.removeItem(at: url.appendingPathExtension("shm"))
                try? FileManager.default.removeItem(at: url.appendingPathExtension("wal"))
                
                return try ModelContainer(for: schema, configurations: [modelConfiguration])
            } catch {
                 fatalError("Could not create ModelContainer even after reset: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}