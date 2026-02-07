// ContentView.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import SwiftUI

// MARK: - ContentView

struct ContentView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        NavigationSplitView {
            presetSidebar
        } detail: {
            detailPane
        }
    }

    // MARK: Sidebar

    private var presetSidebar: some View {
        List(selection: $appState.selectedPresetID) {
            ForEach(appState.presets) { preset in
                Text(preset.name).tag(preset.id)
            }
        }
        .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        .onChange(of: appState.selectedPresetID) { newValue in
            guard let id = newValue,
                  let preset = appState.presets.first(where: { $0.id == id }) else { return }
            appState.apply(preset)
        }
    }

    // MARK: Detail

    private var detailPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                StatusBadge(text: appState.controllerStatus)

                PresetToolbar(appState: appState)

                AxisMappingSection(mapping: $appState.mapping)

                ButtonMappingSection(mapping: $appState.mapping)
            }
            .padding()
        }
    }
}

// MARK: - Status Badge

/// Displays the current controller connection status.
private struct StatusBadge: View {
    let text: String

    private var isConnected: Bool { text.hasPrefix("Connected") }

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(isConnected ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
            Text(text)
                .font(.headline)
        }
    }
}
