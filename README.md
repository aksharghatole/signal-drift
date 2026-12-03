# Signal Drift

A radio-tuning puzzle game for Android. You are the last operator
listening after a global storm.

## Status

Playable MVP loop: main menu → radio console → decoded messages.
Frequency bands unlock as their transmissions are decoded; the Codex archives
all decoded messages. Progress is saved locally in a versioned JSON file at
`user://save.json`. Continue resumes the saved session; Settings can erase it
with confirmation.
The receiver has touch-friendly rotary dials, live interference feedback, and contextual text hints after a missed lock when a transmission provides one.
an instrument-inspired dark theme. Frequency and amplitude alignment are reported
separately as `IN RANGE` or `SEARCHING`; the receiver never reveals exact target
values. The signal meter responds to both dials, so tuning one axis can improve
the reading while the other remains out of range. Treat it as relative guidance,
not confirmation; only Lock confirms a match. Original synthesized receiver hum, UI clicks,
and lock tones work offline; master volume is adjustable in Settings.
Audio is generated as PCM at runtime instead of shipping external OGG assets.
Settings also offers larger transmission text, reduced motion (including instant
message reveal), and an alternate waveform palette. Animated messages can be
revealed immediately using Show full message.

See the Issues page for the roadmap and open work.

## Tech

- Engine: Godot 4.3 (GDScript)
- Target: Android (API 26+)
- Dev env: GitHub Codespaces
- License: MIT (see LICENSE)

## Resume Development

1. Open the Codespace for this repo (or create a new one)
2. Godot is installed automatically via `.devcontainer/setup.sh`
3. Run tests: `./scripts/dev-boot-test.sh`
4. Game entry point: `scenes/Main.tscn`

## Development Commands

    # Run the test suite (clean, no noise)
    ./scripts/dev-boot-test.sh

    # Boot the game headlessly (smoke test)
    godot --headless --path . --quit-after 5

    # Open in the editor
    # Requires local Godot 4.3. Point it at this folder, open project.godot.

## Android test builds

The Android APK workflow produces a signed debug APK on relevant pull requests,
version tags, or manual runs. Download the `signal-drift-debug` artifact from
GitHub Actions. See [Android build and device testing](docs/android-build.md)
for installation, export setup and signing limitations.

## Project structure

    assets/         fonts, audio, icon
    data/           messages.json and content
    scenes/         .tscn scene files
    scripts/
      autoload/     Signals, SceneRouter, MessageDB, SaveManager, AudioManager
      core/         Radio, WaveformDisplay (no UI)
      ui/           one script per screen
    tests/          headless test runner

## License

MIT
