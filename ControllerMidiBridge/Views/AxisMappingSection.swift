// AxisMappingSection.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import SwiftUI

// MARK: - Section

/// Lists every axis with its CC mapping controls.
struct AxisMappingSection: View {
    @Binding var mapping: Mapping

    var body: some View {
        GroupBox("Axes → MIDI CC") {
            VStack(spacing: 12) {
                ForEach(AxisControl.allCases) { axis in
                    if let binding = binding(for: axis) {
                        AxisMappingRow(title: axis.displayName, mapping: binding)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func binding(for axis: AxisControl) -> Binding<AxisMapping>? {
        guard mapping.axes[axis] != nil else { return nil }
        return Binding(
            get: { mapping.axes[axis]! },
            set: { mapping.axes[axis] = $0 }
        )
    }
}

// MARK: - Row

struct AxisMappingRow: View {
    let title: String
    @Binding var mapping: AxisMapping

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text("MIDI CC").font(.subheadline).foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                ccPicker
                IntStepperField(label: "CC", value: $mapping.cc, range: 0...127)
                IntStepperField(label: "Ch", value: $mapping.channel, range: 1...16)
                Toggle("Invert", isOn: $mapping.invert)
            }

            HStack(spacing: 16) {
                FloatSliderField(label: "Deadzone", value: $mapping.deadzone,
                                 range: 0...0.5, step: 0.01)
                FloatSliderField(label: "Smoothing", value: $mapping.smoothingAlpha,
                                 range: 0...1.0, step: 0.01)
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var ccPicker: some View {
        Picker(ccDisplayName(mapping.cc), selection: $mapping.cc) {
            Text(ccDisplayName(mapping.cc)).tag(mapping.cc)
            Divider()
            ForEach(standardCCs) { entry in
                Text("CC\(entry.number) – \(entry.name)").tag(entry.number)
            }
        }
        .pickerStyle(.menu)
        .frame(width: 240, alignment: .leading)
    }
}
