
//  ContentView.swift

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var connection: ConnectionManager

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
