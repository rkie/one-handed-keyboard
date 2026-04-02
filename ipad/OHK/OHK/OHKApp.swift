//  OHKApp.swift

import SwiftUI

@main
struct OHKApp: App {
    @State private var connection = ConnectionManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(connection)
        }
    }
}
