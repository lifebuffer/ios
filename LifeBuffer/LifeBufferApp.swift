//
//  LifeBufferApp.swift
//  LifeBuffer
//
//  Created by nls on 9/21/25.
//

import SwiftUI
import SwiftData

@main
struct LifeBufferApp: App {
    @StateObject private var authManager = AuthenticationManager()
    @StateObject private var appState = AppState()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            User.self,
            Activity.self,
            Context.self,
            Day.self,
            VoiceRecording.self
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
            ContentWrapper()
                .environmentObject(authManager)
                .environmentObject(appState)
        }
        .modelContainer(sharedModelContainer)
    }

    private struct ContentWrapper: View {
        @EnvironmentObject var authManager: AuthenticationManager
        @EnvironmentObject var appState: AppState
        @Environment(\.modelContext) private var modelContext

        var body: some View {
            Group {
                if authManager.isAuthenticated {
                    MainTabView()
                        .environmentObject(authManager)
                        .environmentObject(appState)
                } else {
                    AuthenticationView()
                        .environmentObject(authManager)
                }
            }
            .withThemeEnvironment()
            .accentColor(.customAccent)
            .onAppear {
                // Provide the syncEngine to the authManager when view appears
                print("App: ContentWrapper appeared, setting up SyncEngine...")
                let syncEngine = SyncEngine(modelContext: modelContext)
                authManager.setSyncEngine(syncEngine)

                // Debug: Check if we already have data
                do {
                    let activities = try modelContext.fetch(FetchDescriptor<Activity>())
                    let contexts = try modelContext.fetch(FetchDescriptor<Context>())
                    print("App: Found \(activities.count) activities and \(contexts.count) contexts in local storage")
                } catch {
                    print("App: Error checking local data: \(error)")
                }
            }
        }
    }
}
