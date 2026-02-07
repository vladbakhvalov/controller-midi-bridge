// MappingModels.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import Foundation

// MARK: - Control Identifiers

/// Analog axes available on an extended gamepad.
enum AxisControl: String, CaseIterable, Codable, Identifiable {
    case leftStickX, leftStickY
    case rightStickX, rightStickY
    case leftTrigger, rightTrigger

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .leftStickX:  "Left Stick X"
        case .leftStickY:  "Left Stick Y"
        case .rightStickX: "Right Stick X"
        case .rightStickY: "Right Stick Y"
        case .leftTrigger: "LT"
        case .rightTrigger: "RT"
        }
    }

    /// Whether this control is a trigger (0…1) rather than a stick (-1…+1).
    var isTrigger: Bool {
        self == .leftTrigger || self == .rightTrigger
    }
}

/// Digital buttons available on a gamepad.
enum ButtonControl: String, CaseIterable, Codable, Identifiable {
    case buttonA, buttonB, buttonX, buttonY
    case dpadUp, dpadDown, dpadLeft, dpadRight
    case leftShoulder, rightShoulder

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .buttonA: "A"
        case .buttonB: "B"
        case .buttonX: "X"
        case .buttonY: "Y"
        case .dpadUp:    "D-Pad Up"
        case .dpadDown:  "D-Pad Down"
        case .dpadLeft:  "D-Pad Left"
        case .dpadRight: "D-Pad Right"
        case .leftShoulder:  "LB"
        case .rightShoulder: "RB"
        }
    }
}

// MARK: - Per-Control Mapping Structs

/// Describes how an analog axis maps to a MIDI CC message.
struct AxisMapping: Codable, Equatable {
    /// CC number (0–127).
    var cc: Int
    /// MIDI channel (1–16).
    var channel: Int
    /// Flip axis direction before converting.
    var invert: Bool
    /// Dead-zone radius (0…0.5). Values below this are treated as zero.
    var deadzone: Float
    /// Exponential moving-average alpha (0…1). Higher = more responsive.
    var smoothingAlpha: Float
}

/// Describes how a digital button maps to a MIDI note.
struct ButtonMapping: Codable, Equatable {
    /// MIDI note number (0–127).
    var note: Int
    /// MIDI channel (1–16).
    var channel: Int
    /// Velocity sent on Note On (1–127).
    var velocity: Int
}

// MARK: - Mapping (Full Preset Payload)

/// A complete mapping from every gamepad control to its MIDI message.
struct Mapping: Codable, Equatable {
    var axes: [AxisControl: AxisMapping]
    var buttons: [ButtonControl: ButtonMapping]

    /// Factory-default mapping targeting common Ableton workflows.
    static let `default` = Mapping(
        axes: [
            .leftStickX:  AxisMapping(cc: 1,  channel: 1, invert: false, deadzone: 0.10, smoothingAlpha: 0.25),
            .leftStickY:  AxisMapping(cc: 74, channel: 1, invert: true,  deadzone: 0.10, smoothingAlpha: 0.22),
            .rightStickX: AxisMapping(cc: 10, channel: 1, invert: false, deadzone: 0.10, smoothingAlpha: 0.25),
            .rightStickY: AxisMapping(cc: 71, channel: 1, invert: true,  deadzone: 0.10, smoothingAlpha: 0.22),
            .leftTrigger:  AxisMapping(cc: 11, channel: 1, invert: false, deadzone: 0.00, smoothingAlpha: 0.18),
            .rightTrigger: AxisMapping(cc: 7,  channel: 1, invert: false, deadzone: 0.00, smoothingAlpha: 0.18),
        ],
        buttons: [
            .buttonA: ButtonMapping(note: 60, channel: 1, velocity: 127),
            .buttonB: ButtonMapping(note: 61, channel: 1, velocity: 127),
            .buttonX: ButtonMapping(note: 62, channel: 1, velocity: 127),
            .buttonY: ButtonMapping(note: 63, channel: 1, velocity: 127),
            .dpadUp:    ButtonMapping(note: 64, channel: 1, velocity: 127),
            .dpadDown:  ButtonMapping(note: 65, channel: 1, velocity: 127),
            .dpadLeft:  ButtonMapping(note: 66, channel: 1, velocity: 127),
            .dpadRight: ButtonMapping(note: 67, channel: 1, velocity: 127),
            .leftShoulder:  ButtonMapping(note: 68, channel: 1, velocity: 127),
            .rightShoulder: ButtonMapping(note: 69, channel: 1, velocity: 127),
        ]
    )
}

// MARK: - Thread-Safe Mapping Store

/// Provides lock-protected read/write access to the active ``Mapping``
/// so the gamepad callback thread and the main (UI) thread don't race.
final class MappingStore {
    private let lock = NSLock()
    private var mapping: Mapping

    init(_ mapping: Mapping) {
        self.mapping = mapping
    }

    /// Atomically replaces the entire mapping.
    func update(_ mapping: Mapping) {
        lock.withLock { self.mapping = mapping }
    }

    /// Returns a point-in-time copy of the mapping.
    func snapshot() -> Mapping {
        lock.withLock { mapping }
    }
}

// MARK: - MIDI Helpers

/// Clamps an `Int` to the 0–127 MIDI data byte range.
func clampByte(_ value: Int) -> UInt8 {
    UInt8(min(127, max(0, value)))
}

/// Clamps an `Int` to the 1–16 MIDI channel range and returns `UInt8`.
func clampChannel(_ value: Int) -> UInt8 {
    UInt8(min(16, max(1, value)))
}
