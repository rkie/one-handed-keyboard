//  ContentView.swift

import SwiftUI

struct ContentView: View {
    @Environment(ConnectionManager.self) var connection

    var body: some View {
        switch connection.status {
        case .disconnected, .failed:
            ConnectView()
        case .connecting, .pairing:
            ConnectView()
        case .connected:
            KeyboardView()
        }
    }
}
