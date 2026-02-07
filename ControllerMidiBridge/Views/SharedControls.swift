// SharedControls.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import SwiftUI

// MARK: - IntStepperField

/// A labelled stepper for integer values within a closed range.
struct IntStepperField: View {
    let label: String
    @Binding var value: Int
    var range: ClosedRange<Int>

    var body: some View {
        HStack(spacing: 6) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Stepper(value: $value, in: range) {
                Text("\(value)")
                    .monospacedDigit()
                    .frame(minWidth: 32, alignment: .trailing)
            }
        }
    }
}

// MARK: - FloatSliderField

/// A labelled slider for `Float` values, showing two decimal places.
struct FloatSliderField: View {
    let label: String
    @Binding var value: Float
    var range: ClosedRange<Float>
    var step: Float

    var body: some View {
        HStack(spacing: 6) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Slider(
                value: Binding(
                    get: { Double(value) },
                    set: { value = Float($0) }
                ),
                in: Double(range.lowerBound)...Double(range.upperBound),
                step: Double(step)
            )
            Text(String(format: "%.2f", value))
                .monospacedDigit()
                .frame(minWidth: 40, alignment: .trailing)
        }
        .frame(maxWidth: 340)
    }
}
