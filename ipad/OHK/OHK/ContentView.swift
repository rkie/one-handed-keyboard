//  ContentView.swift

import SwiftUI

struct ContentView: View {
    @Environment(ConnectionManager.self) var connection

    var body: some View {
        switch connection.status {
        case .disconnected, .failed, .connecting, .pairing, .reconnecting:
            ConnectView()
        case .connected, .demo:
            KeyboardView()
        }
    }
}
