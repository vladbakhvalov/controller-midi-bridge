// PresetStore.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import Foundation
import os.log

// MARK: - Preset

/// A named mapping configuration that can be saved and restored.
struct Preset: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    var mapping: Mapping

    init(id: UUID = UUID(), name: String, mapping: Mapping) {
        self.id = id
        self.name = name
        self.mapping = mapping
    }
}

// MARK: - PresetFile (On-Disk Representation)

/// Top-level JSON structure stored on disk.
struct PresetFile: Codable {
    var selectedPresetID: UUID?
    var presets: [Preset]
}

// MARK: - PresetStore

/// Handles loading and saving presets to a JSON file in Application Support.
enum PresetStore {

    private static let log = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ControllerMidiBridge",
        category: "PresetStore"
    )

    private static let fileName = "presets.json"

    /// Directory: `~/Library/Application Support/ControllerMidiBridge/`
    static var directoryURL: URL {
        let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask
        ).first!
        return appSupport.appendingPathComponent("ControllerMidiBridge", isDirectory: true)
    }

    /// Full path to the JSON preset file.
    static var fileURL: URL {
        directoryURL.appendingPathComponent(fileName)
    }

    /// Loads presets from disk, returning a default file when none exists.
    static func load() -> PresetFile {
        let url = fileURL

        guard FileManager.default.fileExists(atPath: url.path) else {
            log.info("No preset file found — using defaults")
            return makeDefault()
        }

        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            let file = try decoder.decode(PresetFile.self, from: data)
            log.info("Loaded \(file.presets.count) preset(s)")
            return file
        } catch {
            log.error("Failed to decode presets: \(error.localizedDescription, privacy: .public)")
            return makeDefault()
        }
    }

    /// Saves the preset file atomically.
    static func save(_ file: PresetFile) {
        do {
            try FileManager.default.createDirectory(
                at: directoryURL,
                withIntermediateDirectories: true
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(file)
            try data.write(to: fileURL, options: .atomic)
            log.debug("Saved \(file.presets.count) preset(s)")
        } catch {
            log.error("Failed to save presets: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: Private

    private static func makeDefault() -> PresetFile {
        let preset = Preset(name: "Default", mapping: .default)
        return PresetFile(selectedPresetID: preset.id, presets: [preset])
    }
}
