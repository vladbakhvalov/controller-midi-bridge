// App.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import SwiftUI

@main
struct ControllerMidiBridgeApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView(appState: appState)
                .frame(minWidth: 780, minHeight: 720)
                .onAppear { _ = appState.bridge }
        }
    }
}

