import "dart:async";
import "dart:convert";

import "package:cloud_firestore/cloud_firestore.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_tts/flutter_tts.dart";
import "package:permission_handler/permission_handler.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:speech_to_text/speech_to_text.dart";
import "package:url_launcher/url_launcher.dart";

// Single shared state for the workable build. Every plugin call is guarded:
// if a plugin is unavailable (tests, emulator, denied permission) the app
// falls back to in-memory values instead of crashing.
final appState = AppState();
final navigatorKey = GlobalKey<NavigatorState>();

class AppState extends ChangeNotifier {
  SharedPreferences? _prefs;
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  String language = "English"; // English | Urdu
  double speechRate = 0.45;
  bool voiceResponses = true;
  bool vibration = true;
  double textScale = 1.0; // 1.0 normal, 1.3 large
  bool voiceSetupDone = false;

  String? pin; // null = no PIN set yet
  String contactName = "";
  String contactPhone = "";

  // Last real results, shown on the result screens.
  String lastReadText = "";
  String lastDescription = "";
  String lastObject = "";
  double lastObjectConfidence = 0.0;

  // History entries: {"type": "Read text"|"Scene"|"Object", "title": ..., "screen": "14"|"17"|"19"}
  var history = [];

  FirebaseFirestore? get _db {
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      language = _prefs?.getString("language") ?? "English";
      speechRate = _prefs?.getDouble("speechRate") ?? 0.45;
      voiceResponses = _prefs?.getBool("voiceResponses") ?? true;
      vibration = _prefs?.getBool("vibration") ?? true;
      textScale = _prefs?.getDouble("textScale") ?? 1.0;
      voiceSetupDone = _prefs?.getBool("voiceSetupDone") ?? false;
      pin = _prefs?.getString("pin");
      contactName = _prefs?.getString("contactName") ?? "";
      contactPhone = _prefs?.getString("contactPhone") ?? "";
      final raw = _prefs?.getString("history");
      if (raw != null && raw.isNotEmpty) {
        history = (jsonDecode(raw) as List)
            .map((e) => Map<String, String>.from(e as Map))
            .toList();
      }
    } catch (_) {
      // In-memory defaults only.
    }
    await _applyTtsSettings();
    notifyListeners();
  }

  Future<void> _save(String key, Object value) async {
    try {
      if (value is String) await _prefs?.setString(key, value);
      if (value is bool) await _prefs?.setBool(key, value);
      if (value is double) await _prefs?.setDouble(key, value);
    } catch (_) {}
  }

  Future<void> _applyTtsSettings() async {
    // Fire-and-forget: a stalled TTS channel must never block app start.
    try {
      unawaited(_tts
          .setLanguage(language == "Urdu" ? "ur-PK" : "en-US")
          .catchError((_) {}));
      unawaited(_tts.setSpeechRate(speechRate).catchError((_) {}));
      unawaited(_tts.setPitch(1.0).catchError((_) {}));
    } catch (_) {}
  }

  // --- Voice output ---------------------------------------------------
  // Fire-and-forget on purpose: the TTS platform call must never block
  // navigation or a test if the platform channel stalls. On a real phone
  // stop() then speak() still run in order.
  Future<void> speak(String text) async {
    if (!voiceResponses || text.trim().isEmpty) return;
    try {
      unawaited(_tts
          .stop()
          .then((_) => _tts.speak(text))
          .catchError((_) {}));
    } catch (_) {}
  }

  Future<void> stopSpeaking() async {
    try {
      unawaited(_tts.stop().catchError((_) {}));
    } catch (_) {}
  }

  void buzz() {
    if (!vibration) return;
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  // --- Settings -------------------------------------------------------
  Future<void> setLanguage(String value) async {
    language = value;
    await _save("language", value);
    await _applyTtsSettings();
    notifyListeners();
  }

  Future<void> cycleSpeechRate() async {
    speechRate = speechRate < 0.4
        ? 0.45
        : speechRate < 0.5
        ? 0.6
        : 0.35;
    await _save("speechRate", speechRate);
    await _applyTtsSettings();
    notifyListeners();
  }

  String get speechRateLabel =>
      speechRate < 0.4 ? "Slow" : speechRate < 0.5 ? "Normal" : "Fast";

  Future<void> toggleVoiceResponses() async {
    voiceResponses = !voiceResponses;
    await _save("voiceResponses", voiceResponses);
    notifyListeners();
  }

  Future<void> toggleVibration() async {
    vibration = !vibration;
    await _save("vibration", vibration);
    notifyListeners();
  }

  Future<void> cycleTextSize() async {
    textScale = textScale < 1.2 ? 1.3 : 1.0;
    await _save("textScale", textScale);
    notifyListeners();
  }

  String get textSizeLabel => textScale < 1.2 ? "Normal" : "Large";

  Future<void> markVoiceSetupDone() async {
    voiceSetupDone = true;
    await _save("voiceSetupDone", true);
    notifyListeners();
  }

  // --- PIN ------------------------------------------------------------
  Future<void> setPin(String value) async {
    pin = value;
    await _save("pin", value);
    notifyListeners();
  }

  // --- Voice input ----------------------------------------------------
  // Listens once and returns what was heard ("" if nothing heard).
  Future<String> listenOnce({String? localeId}) async {
    try {
      final ok = await _stt.initialize();
      if (!ok) return "";
      String heard = "";
      bool done = false;
      await _stt.listen(
        onResult: (r) {
          heard = r.recognizedWords;
          if (r.finalResult) done = true;
        },
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(seconds: 8),
          pauseFor: const Duration(seconds: 3),
          partialResults: false,
          localeId: localeId ??
              (language == "Urdu" ? "ur-PK" : "en-US"),
        ),
      );
      // Wait until listening stops (final result or timeout).
      for (int i = 0; i < 40 && _stt.isListening; i++) {
        await Future.delayed(const Duration(milliseconds: 250));
        if (done) break;
      }
      try {
        await _stt.stop();
      } catch (_) {}
      return heard.trim();
    } catch (_) {
      return "";
    }
  }

  // Dashboard / help voice commands. Returns the screen id to open, or "".
  static String commandTarget(String heard) {
    final h = heard.toLowerCase();
    bool has(List<String> words) => words.any(h.contains);
    if (has(["read text", "parho", "read"])) return "13";
    if (has(["describe", "dekho", "surround"])) return "16";
    if (has(["what is this", "identify", "object"])) return "18";
    if (has(["emergency", "sos", "bachao", "help me"])) return "37";
    if (has(["help"])) return "22";
    if (has(["stop listening", "pause"])) return "26";
    if (has(["go home", "home", "dashboard"])) return "12";
    if (has(["setting", "accessibility"])) return "23";
    if (has(["profile", "account"])) return "32";
    if (has(["recent", "history", "activity"])) return "25";
    if (has(["sign out", "logout", "log out"])) return "33";
    if (has(["language", "urdu", "english"])) return "24";
    return "";
  }

  // --- Permissions ----------------------------------------------------
  Future<bool> requestPermissions() async {
    try {
      final mic = await Permission.microphone.request();
      final cam = await Permission.camera.request();
      return mic.isGranted && cam.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<void> openSystemSettings() async {
    try {
      await openAppSettings();
    } catch (_) {}
  }

  // --- History --------------------------------------------------------
  Future<void> addHistory(String type, String title, String screen) async {
    final entry = {"type": type, "title": title, "screen": screen};
    history.insert(0, entry);
    if (history.length > 20) history = history.sublist(0, 20);
    try {
      await _prefs?.setString("history", jsonEncode(history));
    } catch (_) {}
    try {
      await _db?.collection("history").add({
        ...entry,
        "createdAt": FieldValue.serverTimestamp(),
      });
    } catch (_) {}
    notifyListeners();
  }

  Future<void> clearHistory() async {
    history = [];
    try {
      await _prefs?.setString("history", "[]");
    } catch (_) {}
    notifyListeners();
  }

  // --- Trusted contact + SOS ------------------------------------------
  bool get hasContact => contactPhone.trim().isNotEmpty;

  Future<void> saveContact(String name, String phone) async {
    contactName = name.trim();
    contactPhone = phone.trim();
    await _save("contactName", contactName);
    await _save("contactPhone", contactPhone);
    try {
      await _db?.collection("trusted_contacts").doc("default").set({
        "name": contactName,
        "phone": contactPhone,
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
    notifyListeners();
  }

  // Opens the real phone dialer for the trusted contact.
  Future<bool> callTrustedContact() async {
    if (!hasContact) return false;
    try {
      final uri = Uri(scheme: "tel", path: contactPhone);
      return await launchUrl(uri);
    } catch (_) {
      return false;
    }
  }
}
