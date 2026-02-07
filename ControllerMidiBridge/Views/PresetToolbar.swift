// PresetToolbar.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import SwiftUI

/// Toolbar row with preset name field and CRUD buttons.
struct PresetToolbar: View {
    @ObservedObject var appState: AppState

    var body: some View {
        GroupBox("Presets") {
            HStack(spacing: 12) {
                TextField("Preset name", text: $appState.presetName)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 200)

                Button("Save As New") { appState.saveAsNew() }
                Button("Update") { appState.updateSelected() }
                Button("Delete", role: .destructive) { appState.deleteSelected() }
            }
            .padding(.vertical, 4)
        }
    }
}
