// SignalProcessing.swift
// ControllerMidiBridge
//
// SPDX-License-Identifier: MIT

import QuartzCore // CACurrentMediaTime

// MARK: - AxisConfig

/// Run-time processing parameters derived from an ``AxisMapping``.
struct AxisConfig {
    let cc: UInt8
    let channel: UInt8
    let invert: Bool
    let deadzone: Float      // 0…0.5
    let smoothingAlpha: Float // 0…1
    let minInterval: Double   // seconds between sends

    /// Convenience initialiser that converts an ``AxisMapping`` with safe clamping.
    init(from map: AxisMapping, minInterval: Double = 1.0 / 120.0) {
        self.cc = clampByte(map.cc)
        self.channel = clampChannel(map.channel)
        self.invert = map.invert
        self.deadzone = min(0.5, max(0, map.deadzone))
        self.smoothingAlpha = min(1, max(0, map.smoothingAlpha))
        self.minInterval = minInterval
    }
}

// MARK: - AxisProcessor

/// Applies dead-zone, smoothing (EMA), and rate-limiting to a single axis,
/// emitting a 7-bit MIDI value only when it actually changes.
final class AxisProcessor {

    private var smoothed: Float = 0
    private var lastSentValue: UInt8 = .max
    private var lastSentTime: Double = 0

    /// Processes a raw axis sample.
    ///
    /// - Parameters:
    ///   - raw: Raw value from GameController (stick: -1…+1, trigger: 0…1).
    ///   - config: Current processing parameters.
    ///   - isTrigger: `true` for 0…1 trigger inputs, `false` for -1…+1 stick axes.
    /// - Returns: A 0–127 value if the output changed and the rate limit has elapsed;
    ///            `nil` otherwise (caller should not send).
    func process(raw: Float, config: AxisConfig, isTrigger: Bool) -> UInt8? {
        var x = config.invert ? -raw : raw

        if isTrigger {
            x = x.clamped(to: 0...1)
        } else {
            x = Self.applyDeadzone(x, radius: config.deadzone)
            x = (x + 1) * 0.5   // map -1…+1 → 0…1
        }

        // Exponential moving average
        smoothed += config.smoothingAlpha * (x - smoothed)

        let midi7 = UInt8(min(127, max(0, lroundf(smoothed * 127))))

        let now = CACurrentMediaTime()
        guard midi7 != lastSentValue,
              (now - lastSentTime) >= config.minInterval else {
            return nil
        }

        lastSentValue = midi7
        lastSentTime = now
        return midi7
    }

    /// Resets internal state (useful when switching presets).
    func reset() {
        smoothed = 0
        lastSentValue = .max
        lastSentTime = 0
    }

    // MARK: Private

    /// Removes small movements around center and rescales the remaining range.
    private static func applyDeadzone(_ value: Float, radius dz: Float) -> Float {
        let magnitude = abs(value)
        guard magnitude >= dz else { return 0 }
        let sign: Float = value >= 0 ? 1 : -1
        return sign * (magnitude - dz) / (1 - dz)
    }
}

// MARK: - Float + Clamped

private extension Float {
    func clamped(to range: ClosedRange<Float>) -> Float {
        min(range.upperBound, max(range.lowerBound, self))
    }
}
