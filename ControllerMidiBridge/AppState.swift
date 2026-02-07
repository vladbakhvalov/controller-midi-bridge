// AppState.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import Combine
import Foundation
import os.log

// MARK: - AppState

/// Central observable object that owns the MIDI engine, controller bridge,
/// mapping store, and preset list.  Acts as the single source of truth for the UI.
final class AppState: ObservableObject {

    // MARK: Published state

    /// The currently active mapping.  Writing to it also pushes changes
    /// to the thread-safe ``MappingStore`` consumed by the bridge.
    @Published var mapping: Mapping {
        didSet { mappingStore.update(mapping) }
    }

    @Published var presets: [Preset]
    @Published var selectedPresetID: UUID?
    @Published var presetName: String = ""
    @Published var controllerStatus: String = "Waiting for controller…"

    // MARK: Services

    let midi: MIDIEngine
    private let mappingStore: MappingStore

    /// The bridge is created lazily so that callers can hold a strong reference
    /// without triggering setup before the engine is ready.
    private(set) lazy var bridge: ControllerBridge = ControllerBridge(
        midi: midi,
        mappingStore: mappingStore,
        onConnect: { [weak self] name in
            DispatchQueue.main.async { self?.controllerStatus = "Connected: \(name)" }
        },
        onDisconnect: { [weak self] name in
            DispatchQueue.main.async { self?.controllerStatus = "Disconnected: \(name)" }
        }
    )

    private static let log = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ControllerMidiBridge",
        category: "AppState"
    )

    // MARK: Lifecycle

    init() {
        let file = PresetStore.load()
        let initial: Mapping

        if let id = file.selectedPresetID,
           let preset = file.presets.first(where: { $0.id == id }) {
            initial = preset.mapping
        } else {
            initial = file.presets.first?.mapping ?? .default
        }

        // Initialise stored properties before using `self`.
        self.mapping = initial
        self.presets = file.presets
        self.selectedPresetID = file.selectedPresetID
        self.mappingStore = MappingStore(initial)

        do {
            self.midi = try MIDIEngine()
        } catch {
            Self.log.fault("MIDI engine init failed: \(error.localizedDescription, privacy: .public)")
            fatalError("Cannot create MIDI engine: \(error.localizedDescription)")
        }

        // Derive UI label
        if let id = selectedPresetID,
           let preset = presets.first(where: { $0.id == id }) {
            presetName = preset.name
        } else if let first = presets.first {
            presetName = first.name
            selectedPresetID = first.id
        } else {
            presetName = "Default"
            let fallback = Preset(name: presetName, mapping: mapping)
            presets = [fallback]
            selectedPresetID = fallback.id
            persist()
        }
    }

    // MARK: Preset Actions

    /// Switches to an existing preset.
    func apply(_ preset: Preset) {
        mapping = preset.mapping
        selectedPresetID = preset.id
        presetName = preset.name
        persist()
    }

    /// Creates a brand-new preset from the current mapping.
    func saveAsNew() {
        let name = sanitisedName ?? "Preset \(presets.count + 1)"
        let preset = Preset(name: name, mapping: mapping)
        presets.append(preset)
        selectedPresetID = preset.id
        presetName = name
        persist()
    }

    /// Overwrites the currently selected preset with the current mapping/name.
    func updateSelected() {
        guard let id = selectedPresetID,
              let idx = presets.firstIndex(where: { $0.id == id }) else {
            saveAsNew()
            return
        }
        if let name = sanitisedName { presets[idx].name = name }
        presets[idx].mapping = mapping
        persist()
    }

    /// Deletes the currently selected preset (always keeps at least one).
    func deleteSelected() {
        guard let id = selectedPresetID else { return }
        presets.removeAll { $0.id == id }

        if let first = presets.first {
            apply(first)
        } else {
            let fallback = Preset(name: "Default", mapping: .default)
            presets = [fallback]
            apply(fallback)
        }
    }

    // MARK: Private

    private var sanitisedName: String? {
        let trimmed = presetName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func persist() {
        let file = PresetFile(selectedPresetID: selectedPresetID, presets: presets)
        PresetStore.save(file)
    }
}
