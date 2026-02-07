# ControllerMidiBridge

A macOS app that turns an Xbox (or any MFi) game controller into a fully
configurable MIDI controller — ideal for live performance with Ableton Live,
Logic Pro, or any DAW that accepts MIDI input.

## Features

- **Virtual MIDI Source** — appears as *XboxMidiBridge* in every DAW's MIDI settings (CoreMIDI).
- **Xbox / MFi controller support** — connects via Bluetooth or USB using `GameController.framework`.
- **Analog axes → MIDI CC** — sticks and triggers send Control Change messages with configurable dead-zone, EMA smoothing, and rate limiting.
- **Buttons → MIDI Notes** — face buttons, D-pad, and shoulders send Note On/Off with adjustable note number, channel, and velocity.
- **Preset system** — save / load / delete named presets; stored as JSON in `~/Library/Application Support/ControllerMidiBridge/`.
- **SwiftUI interface** — clean mapping editor with CC picker, note name display, and per-axis tuning sliders.
- **Background input** — keeps receiving controller events even when the DAW has focus.

## Default Mapping

| Control       | MIDI Message | Typical Use           |
|---------------|--------------|-----------------------|
| Left Stick X  | CC 1         | Modulation / Pan      |
| Left Stick Y  | CC 74        | Filter Cutoff         |
| Right Stick X | CC 10        | Pan                   |
| Right Stick Y | CC 71        | Resonance             |
| LT            | CC 11        | Expression / Volume   |
| RT            | CC 7         | Channel Volume        |
| A B X Y       | Notes 60–63  | Clip launch / Drums   |
| D-pad         | Notes 64–67  | Scene changes         |
| LB / RB       | Notes 68–69  | Record / Arm          |

All values are fully editable in the GUI.

## Requirements

| Requirement | Version |
|-------------|---------|
| macOS       | 13+     |
| Xcode       | 15+     |

No third-party dependencies — only system frameworks (CoreMIDI, GameController, SwiftUI).

## Build & Run

```bash
# Clone
git clone https://github.com/vladbakhvalov/controller-midi-bridge.git
cd ControllerMidiBridge

# Open in Xcode
open ControllerMidiBridge.xcodeproj

# Or build from CLI
xcodebuild -scheme ControllerMidiBridge -configuration Release build
```

Then press **⌘R** in Xcode.

## Setting Up in Ableton Live

1. **Preferences → Link/Tempo/MIDI**
2. Find **XboxMidiBridge** in the MIDI Ports table.
3. Enable **Track** (for instruments) and/or **Remote** (for mapping to controls).
4. Use Ableton's *MIDI Map Mode* (⌘M) to assign incoming CC/Notes to parameters.

## License

This project is licensed under the [MIT License](LICENSE).
