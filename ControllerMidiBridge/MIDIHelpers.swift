// MIDIHelpers.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT
//
// UI-oriented utilities: human-readable CC names, note names, etc.

import Foundation

// MARK: - Standard CC Table

/// Well-known MIDI CC numbers and their conventional names.
struct StandardCC: Identifiable {
    let number: Int
    let name: String
    var id: Int { number }
}

/// Commonly used CC numbers for quick selection in the UI.
let standardCCs: [StandardCC] = [
    StandardCC(number: 1,  name: "Modulation Wheel"),
    StandardCC(number: 7,  name: "Channel Volume"),
    StandardCC(number: 10, name: "Pan"),
    StandardCC(number: 11, name: "Expression"),
    StandardCC(number: 64, name: "Sustain Pedal"),
    StandardCC(number: 71, name: "Resonance"),
    StandardCC(number: 74, name: "Filter Cutoff"),
    StandardCC(number: 91, name: "Reverb Level"),
    StandardCC(number: 93, name: "Chorus Level"),
]

/// Returns a display string for a CC number, e.g. `"CC74 – Filter Cutoff"`.
func ccDisplayName(_ number: Int) -> String {
    if let entry = standardCCs.first(where: { $0.number == number }) {
        return "CC\(entry.number) – \(entry.name)"
    }
    return "CC\(number)"
}

// MARK: - MIDI Note Name

private let noteNames = ["C", "C#", "D", "D#", "E", "F",
                          "F#", "G", "G#", "A", "A#", "B"]

/// Converts a MIDI note number (0–127) to scientific pitch notation, e.g. `"C4"`.
func midiNoteName(_ n: Int) -> String {
    let note = ((n % 12) + 12) % 12
    let octave = (n / 12) - 1
    return "\(noteNames[note])\(octave)"
}
