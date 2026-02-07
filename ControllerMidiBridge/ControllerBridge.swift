// ControllerBridge.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import Foundation
import GameController
import os.log

// MARK: - ControllerBridge

/// Listens to GameController events, converts them through ``AxisProcessor``
/// / the active ``Mapping``, and forwards the result to ``MIDIEngine``.
final class ControllerBridge {

    // MARK: Dependencies

    private let midi: MIDIEngine
    private let mappingStore: MappingStore
    private let onConnect: (String) -> Void
    private let onDisconnect: (String) -> Void

    // MARK: Per-axis state

    /// One processor per analog axis to keep EMA state independent.
    private var processors: [AxisControl: AxisProcessor] = {
        var map = [AxisControl: AxisProcessor]()
        for axis in AxisControl.allCases { map[axis] = AxisProcessor() }
        return map
    }()

    private static let log = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ControllerMidiBridge",
        category: "ControllerBridge"
    )

    // MARK: Lifecycle

    init(
        midi: MIDIEngine,
        mappingStore: MappingStore,
        onConnect: @escaping (String) -> Void,
        onDisconnect: @escaping (String) -> Void
    ) {
        self.midi = midi
        self.mappingStore = mappingStore
        self.onConnect = onConnect
        self.onDisconnect = onDisconnect

        #if os(macOS)
        GCController.shouldMonitorBackgroundEvents = true
        #endif

        observeControllerNotifications()
        startDiscovery()
        attachAlreadyConnected()
    }

    // MARK: - Notifications

    private func observeControllerNotifications() {
        NotificationCenter.default.addObserver(
            forName: .GCControllerDidConnect,
            object: nil, queue: .main
        ) { [weak self] note in
            guard let ctrl = note.object as? GCController else { return }
            self?.attach(ctrl)
        }

        NotificationCenter.default.addObserver(
            forName: .GCControllerDidDisconnect,
            object: nil, queue: .main
        ) { [weak self] note in
            guard let ctrl = note.object as? GCController else { return }
            let name = ctrl.vendorName ?? "Unknown"
            Self.log.info("Controller disconnected: \(name, privacy: .public)")
            self?.onDisconnect(name)
        }
    }

    private func startDiscovery() {
        #if os(macOS)
        GCController.startWirelessControllerDiscovery(completionHandler: nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
            GCController.stopWirelessControllerDiscovery()
        }
        #endif
    }

    private func attachAlreadyConnected() {
        for controller in GCController.controllers() {
            attach(controller)
        }
    }

    // MARK: - Attaching a Controller

    private func attach(_ controller: GCController) {
        let name = controller.vendorName ?? "Unknown"
        Self.log.info("Controller connected: \(name, privacy: .public)")
        onConnect(name)

        if let gp = controller.extendedGamepad {
            bindExtendedGamepad(gp)
        } else if let gp = controller.gamepad {
            bindBasicGamepad(gp)
        } else if let mgp = controller.microGamepad {
            bindMicroGamepad(mgp)
        } else {
            Self.log.warning("No supported gamepad profile on \(name, privacy: .public)")
        }
    }

    // MARK: - Extended Gamepad Bindings

    private func bindExtendedGamepad(_ gp: GCExtendedGamepad) {
        // Sticks
        bindAxis(gp.leftThumbstick.xAxis,  to: .leftStickX)
        bindAxis(gp.leftThumbstick.yAxis,  to: .leftStickY)
        bindAxis(gp.rightThumbstick.xAxis, to: .rightStickX)
        bindAxis(gp.rightThumbstick.yAxis, to: .rightStickY)

        // Triggers
        bindTrigger(gp.leftTrigger,  to: .leftTrigger)
        bindTrigger(gp.rightTrigger, to: .rightTrigger)

        // Face buttons
        bindButton(gp.buttonA, to: .buttonA)
        bindButton(gp.buttonB, to: .buttonB)
        bindButton(gp.buttonX, to: .buttonX)
        bindButton(gp.buttonY, to: .buttonY)

        // D-pad
        bindButton(gp.dpad.up,    to: .dpadUp)
        bindButton(gp.dpad.down,  to: .dpadDown)
        bindButton(gp.dpad.left,  to: .dpadLeft)
        bindButton(gp.dpad.right, to: .dpadRight)

        // Shoulders
        bindButton(gp.leftShoulder,  to: .leftShoulder)
        bindButton(gp.rightShoulder, to: .rightShoulder)
    }

    private func bindBasicGamepad(_ gp: GCGamepad) {
        bindButton(gp.buttonA, to: .buttonA)
        bindButton(gp.buttonB, to: .buttonB)
        bindButton(gp.buttonX, to: .buttonX)
        bindButton(gp.buttonY, to: .buttonY)

        bindButton(gp.dpad.up,    to: .dpadUp)
        bindButton(gp.dpad.down,  to: .dpadDown)
        bindButton(gp.dpad.left,  to: .dpadLeft)
        bindButton(gp.dpad.right, to: .dpadRight)

        bindButton(gp.leftShoulder,  to: .leftShoulder)
        bindButton(gp.rightShoulder, to: .rightShoulder)
    }

    private func bindMicroGamepad(_ mgp: GCMicroGamepad) {
        bindButton(mgp.buttonA, to: .buttonA)
        bindButton(mgp.buttonX, to: .buttonX)

        bindButton(mgp.dpad.up,    to: .dpadUp)
        bindButton(mgp.dpad.down,  to: .dpadDown)
        bindButton(mgp.dpad.left,  to: .dpadLeft)
        bindButton(mgp.dpad.right, to: .dpadRight)
    }

    // MARK: - Generic Bind Helpers

    /// Binds an analog stick axis to a CC via the appropriate ``AxisProcessor``.
    private func bindAxis(_ axis: GCControllerAxisInput, to control: AxisControl) {
        axis.valueChangedHandler = { [weak self] _, value in
            self?.handleAxis(control, value: value, isTrigger: false)
        }
    }

    /// Binds an analog trigger to a CC.
    private func bindTrigger(_ trigger: GCControllerButtonInput, to control: AxisControl) {
        trigger.valueChangedHandler = { [weak self] _, value, _ in
            self?.handleAxis(control, value: value, isTrigger: true)
        }
    }

    /// Binds a digital button to a MIDI note.
    private func bindButton(_ button: GCControllerButtonInput, to control: ButtonControl) {
        button.pressedChangedHandler = { [weak self] _, _, pressed in
            self?.handleButton(control, pressed: pressed)
        }
    }

    // MARK: - Event Handlers (shared logic)

    private func handleAxis(_ control: AxisControl, value: Float, isTrigger: Bool) {
        let mapping = mappingStore.snapshot()
        guard let map = mapping.axes[control],
              let processor = processors[control] else { return }

        let config = AxisConfig(from: map)
        if let ccValue = processor.process(raw: value, config: config, isTrigger: isTrigger) {
            midi.sendCC(controller: config.cc, value: ccValue, channel: config.channel)
        }
    }

    private func handleButton(_ control: ButtonControl, pressed: Bool) {
        let mapping = mappingStore.snapshot()
        guard let map = mapping.buttons[control] else { return }

        let note = clampByte(map.note)
        let channel = clampChannel(map.channel)
        let velocity = clampByte(map.velocity)

        if pressed {
            midi.sendNoteOn(note: note, velocity: velocity, channel: channel)
        } else {
            midi.sendNoteOff(note: note, channel: channel)
        }
    }
}
