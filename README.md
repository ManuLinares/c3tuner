# c3tuner

![c3tuner preview](preview.png)

Instrument tuner in C3. Runs on **Android** and Linux (Wayland).

## Requirements

<img src="https://c3-lang.org/assets/logo.svg" align="right" height="120" />

- c3c
- Linux: PulseAudio or PipeWire-Pulse
- Android: the NDK (`c3c fetch-sdk android`), the Android SDK build-tools and platform, `java`, `adb`

## Build

```sh
c3c build linux             # build/c3tuner
c3c test linux
c3c build apk --trust=full  # build/c3tuner.apk, for 64 and 32-bit phones
adb install -r build/c3tuner.apk
```

The SDK paths used by the `apk` target are set in `project.json`.
It signs with `~/.android/debug.keystore` (password `android`). If missing:

```sh
mkdir -p ~/.android && keytool -genkeypair -keystore ~/.android/debug.keystore -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
```

## Usage

```
c3tuner [options]
  -h, --help         Show this help
  -w, --wav FILE     Analyse a WAV file and print detections (no GUI)
      --a4 HZ        Reference frequency for A4 (default 440)
  -v, --verbose      Print rejected analysis windows too
```

The button at the bottom right switches between chromatic and guitar. Tap a string, or the note, to lock the tuner to it; tap again to unlock.

Keys: G switches instrument, 1-6 lock strings, Up/Down change A4 by 1 Hz, Esc (Back on Android) quits.

## Special thanks

To [Tuner](https://codeberg.org/thetwom/Tuner) by Michael Moessner, whose pitch detection this tuner is based on. Amazing work.
