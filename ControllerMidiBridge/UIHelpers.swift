import Foundation

// MARK: - UI Helpers

struct StandardCCEntry: Identifiable {
    let number: Int
    let name: String
    var id: Int { number }
}

let standardCCs: [StandardCCEntry] = [
    StandardCCEntry(number: 1, name: "Modulation Wheel"),
    StandardCCEntry(number: 7, name: "Channel Volume"),
    StandardCCEntry(number: 10, name: "Pan"),
    StandardCCEntry(number: 11, name: "Expression"),
    StandardCCEntry(number: 64, name: "Sustain Pedal"),
    StandardCCEntry(number: 71, name: "Resonance"),
    StandardCCEntry(number: 74, name: "Filter Cutoff"),
    StandardCCEntry(number: 91, name: "Reverb Level"),
    StandardCCEntry(number: 93, name: "Chorus Level")
]

func ccDisplayName(_ number: Int) -> String {
    if let entry = standardCCs.first(where: { $0.number == number }) {
        return "CC\(entry.number) – \(entry.name)"
    } else {
        return "CC\(number)"
    }
}

func midiNoteName(_ n: Int) -> String {
    let names = ["C","C#","D","D#","E","F","F#","G","G#","A","A#","B"]
    let note = ((n % 12) + 12) % 12
    let octave = (n / 12) - 1
    return "\(names[note])\(octave)"
}
