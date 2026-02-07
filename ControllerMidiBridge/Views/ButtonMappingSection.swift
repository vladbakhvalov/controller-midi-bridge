// ButtonMappingSection.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import SwiftUI

// MARK: - Section

/// Lists every button with its Note mapping controls.
struct ButtonMappingSection: View {
    @Binding var mapping: Mapping

    var body: some View {
        GroupBox("Buttons → MIDI Notes") {
            VStack(spacing: 12) {
                ForEach(ButtonControl.allCases) { button in
                    if let binding = binding(for: button) {
                        ButtonMappingRow(title: button.displayName, mapping: binding)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func binding(for button: ButtonControl) -> Binding<ButtonMapping>? {
        guard mapping.buttons[button] != nil else { return nil }
        return Binding(
            get: { mapping.buttons[button]! },
            set: { mapping.buttons[button] = $0 }
        )
    }
}

// MARK: - Row

struct ButtonMappingRow: View {
    let title: String
    @Binding var mapping: ButtonMapping

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text("MIDI Note").font(.subheadline).foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                IntStepperField(label: "Note", value: $mapping.note, range: 0...127)
                Text(midiNoteName(mapping.note))
                    .frame(minWidth: 40, alignment: .leading)
                    .foregroundStyle(.secondary)
                IntStepperField(label: "Ch", value: $mapping.channel, range: 1...16)
                IntStepperField(label: "Vel", value: $mapping.velocity, range: 1...127)
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
