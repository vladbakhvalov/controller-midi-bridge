// MIDIEngine.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import CoreMIDI
import os.log

// MARK: - MIDIEngine

/// Creates and owns a virtual CoreMIDI source endpoint visible to any DAW.
final class MIDIEngine {

    // MARK: Properties

    /// Human-readable name shown in DAW MIDI-port lists.
    let portName: String

    private var client = MIDIClientRef()
    private var source = MIDIEndpointRef()

    private static let log = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ControllerMidiBridge",
        category: "MIDIEngine"
    )

    // MARK: Lifecycle

    /// - Parameter portName: Name visible in DAW MIDI settings.
    /// - Throws: ``MIDIEngineError`` when CoreMIDI setup fails.
    init(portName: String = "XboxMidiBridge") throws {
        self.portName = portName

        let clientResult = MIDIClientCreate(
            "\(portName)Client" as CFString, nil, nil, &client
        )
        guard clientResult == noErr else {
            throw MIDIEngineError.clientCreationFailed(clientResult)
        }

        let sourceResult = MIDISourceCreate(
            client, portName as CFString, &source
        )
        guard sourceResult == noErr else {
            throw MIDIEngineError.sourceCreationFailed(sourceResult)
        }

        Self.log.info("Virtual MIDI source created: \(portName, privacy: .public)")
    }

    deinit {
        MIDIEndpointDispose(source)
        MIDIClientDispose(client)
        Self.log.debug("MIDIEngine disposed")
    }

    // MARK: Public API

    /// Sends a Control Change message.
    func sendCC(controller cc: UInt8, value: UInt8, channel: UInt8 = 1) {
        let status: UInt8 = 0xB0 | Self.channelNibble(channel)
        send([status, cc & 0x7F, value & 0x7F])
    }

    /// Sends a Note On message.
    func sendNoteOn(note: UInt8, velocity: UInt8, channel: UInt8 = 1) {
        let status: UInt8 = 0x90 | Self.channelNibble(channel)
        send([status, note & 0x7F, velocity & 0x7F])
    }

    /// Sends a Note Off message.
    func sendNoteOff(note: UInt8, channel: UInt8 = 1) {
        let status: UInt8 = 0x80 | Self.channelNibble(channel)
        send([status, note & 0x7F, 0])
    }

    // MARK: Private

    private func send(_ bytes: [UInt8]) {
        bytes.withUnsafeBufferPointer { buf in
            guard let ptr = buf.baseAddress else { return }
            var list = MIDIPacketList()
            var pkt = MIDIPacketListInit(&list)
            pkt = MIDIPacketListAdd(&list, 1024, pkt, 0, buf.count, ptr)

            let result = MIDIReceived(source, &list)
            if result != noErr {
                Self.log.warning("MIDIReceived error: \(result)")
            }
        }
    }

    /// Converts 1-based channel (1–16) to 0-based nibble (0x00–0x0F).
    private static func channelNibble(_ ch: UInt8) -> UInt8 {
        UInt8((max(1, min(16, Int(ch))) - 1) & 0x0F)
    }
}

// MARK: - MIDIEngineError

enum MIDIEngineError: Error, LocalizedError {
    case clientCreationFailed(OSStatus)
    case sourceCreationFailed(OSStatus)

    var errorDescription: String? {
        switch self {
        case .clientCreationFailed(let s):
            "Failed to create MIDI client (OSStatus \(s))"
        case .sourceCreationFailed(let s):
            "Failed to create MIDI source (OSStatus \(s))"
        }
    }
}
