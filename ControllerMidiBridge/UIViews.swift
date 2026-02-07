import SwiftUI

struct ContentView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        NavigationSplitView {
            List(selection: $appState.selectedPresetID) {
                ForEach(appState.presets) { preset in
                    Text(preset.name).tag(preset.id)
                }
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
            .onChange(of: appState.selectedPresetID) { newValue in
                guard let id = newValue,
                      let preset = appState.presets.first(where: { $0.id == id }) else { return }
                appState.applyPreset(preset)
            }
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(appState.controllerStatus)
                        .font(.headline)

                    PresetControlsView(appState: appState)

                    AxisMappingSection(mapping: $appState.mapping)
                    ButtonMappingSection(mapping: $appState.mapping)
                }
                .padding(16)
            }
        }
    }
}

struct PresetControlsView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Presets").font(.title2)
            HStack(spacing: 12) {
                TextField("Preset name", text: $appState.presetName)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 220)
                Button("Save As New") { appState.saveAsNewPreset() }
                Button("Update Selected") { appState.updateSelectedPreset() }
                Button("Delete") { appState.deleteSelectedPreset() }
            }
        }
    }
}

struct AxisMappingSection: View {
    @Binding var mapping: Mapping

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Axes (CC)").font(.title2)
            ForEach(AxisControl.allCases) { axis in
                if let axisBinding = bindingForAxis(axis) {
                    AxisMappingRow(title: axis.displayName, mapping: axisBinding)
                }
            }
        }
    }

    private func bindingForAxis(_ axis: AxisControl) -> Binding<AxisMapping>? {
        guard mapping.axes[axis] != nil else { return nil }
        return Binding(
            get: { mapping.axes[axis]! },
            set: { mapping.axes[axis] = $0 }
        )
    }
}

struct AxisMappingRow: View {
    let title: String
    @Binding var mapping: AxisMapping

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text("Sends: MIDI CC")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            }
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Control").font(.caption)
                    Picker(ccDisplayName(mapping.cc), selection: $mapping.cc) {
                        Text("\(ccDisplayName(mapping.cc))").tag(mapping.cc)
                        Divider()
                        ForEach(standardCCs) { entry in
                            Text("CC\(entry.number) – \(entry.name)").tag(entry.number)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(width: 240, alignment: .leading)
                }
                IntStepperField(label: "CC", value: $mapping.cc, range: 0...127)
                IntStepperField(label: "Channel", value: $mapping.channel, range: 1...16)
                Toggle("Invert", isOn: $mapping.invert)
            }
            HStack(spacing: 16) {
                FloatSliderField(label: "Deadzone", value: $mapping.deadzone, range: 0...0.5, step: 0.01)
                FloatSliderField(label: "Smoothing", value: $mapping.smoothingAlpha, range: 0...1.0, step: 0.01)
            }
        }
        .padding(12)
        .background(Color(NSColor.windowBackgroundColor).opacity(0.4))
        .cornerRadius(8)
    }
}

struct ButtonMappingSection: View {
    @Binding var mapping: Mapping

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Buttons (Notes)").font(.title2)
            ForEach(ButtonControl.allCases) { button in
                if let buttonBinding = bindingForButton(button) {
                    ButtonMappingRow(title: button.displayName, mapping: buttonBinding)
                }
            }
        }
    }

    private func bindingForButton(_ button: ButtonControl) -> Binding<ButtonMapping>? {
        guard mapping.buttons[button] != nil else { return nil }
        return Binding(
            get: { mapping.buttons[button]! },
            set: { mapping.buttons[button] = $0 }
        )
    }
}

struct ButtonMappingRow: View {
    let title: String
    @Binding var mapping: ButtonMapping

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text("Sends: MIDI Note")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            }
            HStack(spacing: 12) {
                IntStepperField(label: "Note", value: $mapping.note, range: 0...127)
                Text(midiNoteName(mapping.note))
                    .frame(minWidth: 44, alignment: .leading)
                    .font(.body)
                IntStepperField(label: "Channel", value: $mapping.channel, range: 1...16)
                IntStepperField(label: "Velocity", value: $mapping.velocity, range: 1...127)
            }
        }
        .padding(12)
        .background(Color(NSColor.windowBackgroundColor).opacity(0.4))
        .cornerRadius(8)
    }
}

struct IntStepperField: View {
    let label: String
    @Binding var value: Int
    var range: ClosedRange<Int>

    var body: some View {
        HStack(spacing: 8) {
            Text(label)
            Stepper(value: $value, in: range) {
                Text("\(value)")
                    .frame(minWidth: 36, alignment: .trailing)
            }
        }
    }
}

struct FloatSliderField: View {
    let label: String
    @Binding var value: Float
    var range: ClosedRange<Float>
    var step: Float

    var body: some View {
        HStack(spacing: 8) {
            Text(label)
            Slider(value: Binding(
                get: { Double(value) },
                set: { value = Float($0) }
            ), in: Double(range.lowerBound)...Double(range.upperBound), step: Double(step))
            Text(String(format: "%.2f", value))
                .frame(minWidth: 44, alignment: .trailing)
        }
        .frame(maxWidth: 360)
    }
}
