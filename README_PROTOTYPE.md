# Assisting Eye — workable build v2.0.0

Clickable, working front-end built from the Figma design
(`project-mad`, 44 screens, 01–44). For the presentation on 13 Nov 2026.

## What really works (no AI, no account, no server)

- **Read text (13 → 14/15):** real camera, tap to scan, on-device OCR
  (ML Kit, Latin script) reads the printed text and speaks it aloud.
  First use downloads the on-device model once (needs internet once).
- **Describe surroundings (16 → 17):** real camera + on-device image
  labelling. It names what it sees (for example "chair, table, cup") and
  speaks the description. It cannot write a rich scene description —
  that would need vision AI.
- **Identify object (18 → 19/20):** real camera + on-device image
  labelling. It announces the best-matching label with its confidence.
- **Voice commands (12, 22):** tap “Tap and speak a command” and speak —
  “Read text”, “Describe surroundings”, “What is this?”, “Help”,
  “Stop listening”, “Go home”, “Emergency help”, “Settings”, and more
  (also “parho”, “dekho”, “bachao”). Speech recognition is on-device /
  system-based; nothing is sent to an AI service.
- **Voice login (05) and voice setup (03):** real speech recognition
  listens for the passphrase / sample phrase. Honest limit: without
  voice biometrics, any voice that speaks is accepted — the PIN is the
  real security.
- **PIN (07):** the first 4-digit PIN you enter becomes your PIN, saved
  only on the phone. After that, only that PIN signs you in; a wrong PIN
  shows “PIN not verified” (08). Forgot PIN → 35/36.
- **Settings (23) and Language (24):** speech speed, spoken responses,
  vibration and text size really change and are saved. Choosing Urdu
  switches the voice output language (ur-PK); screen text stays English
  in this build.
- **Recent activity (25):** a real list of what you actually read,
  described and identified, saved on the phone. “Clear history” asks
  first, then really clears it.
- **SOS (37–43):** add a trusted contact (name + phone, saved on the
  phone), confirm it, and “Confirm call” really opens the phone dialer
  to call them. Location sharing is not in this build.

## Demo notes

- The small list icon (top-right of every screen) opens **All screens**,
  so any of the 44 can be opened directly for checking.
- Screens 28–31 (errors), 33–36 and 44 are reachable from the All
  screens list and through the normal flows.
- Permissions: the app asks for microphone + camera when you continue
  from screen 01. If you deny them, use screens 29/30 to open settings.

## Run it

```
flutter pub get
flutter run            # or: flutter build apk --release
```

Requires Flutter 3.47+ and Android SDK. Test on a real phone — the
emulator camera and microphone do not work well for this app.

Release APK built from this source is `Assisting-Eye-v2.0.0.apk`
(version 2.0.0+2).

## Files

- `lib/main.dart` — design tokens, all 44 screen specs, navigation,
  PIN / voice-sample / voice-login / language / contact screens.
- `lib/app_state.dart` — settings, PIN, history, contact, TTS/STT,
  permissions, SOS dialer.
- `lib/camera_screen.dart` — real camera capture + ML Kit OCR and
  image labelling.
- `test/widget_test.dart` — widget tests (first screen, navigation
  01 → 02 → 03, PIN sign-in, 44 screens registered).
