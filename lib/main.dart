import "dart:async";

import "package:firebase_auth/firebase_auth.dart";
import "package:firebase_core/firebase_core.dart";
import "package:flutter/material.dart";

import "app_state.dart";
import "camera_screen.dart";
import "firebase_options.dart";
import "screens/trusted_contact_screen.dart";


// Assisting Eye — workable build (v2) from the Figma design (44 screens).
// Real features, no AI: on-device OCR for Read text, on-device image
// labelling for Describe/Identify, speech-to-text voice commands,
// text-to-speech prompts, a real PIN stored on the phone, real settings,
// real recent-activity history, and a real SOS dialer call.
// First use downloads the on-device ML Kit model once (needs internet once).

Future<void> _ensureSignedIn() async {
  try {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
  } catch (_) {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await _ensureSignedIn();
  } catch (_) {}
  // Startup must never fail: if loading saved settings fails for any
  // reason, the app still opens with in-memory defaults.
  try {
    await appState.init();
  } catch (_) {}
  runApp(const AssistingEyeApp());
}

class AE {
  static const bg = Color(0xFF0A0E13);
  static const card = Color(0xFF143C3B);
  static const cardDark = Color(0xFF0F2423);
  static const accent = Color(0xFF00D1C1);
  static const accentText = Color(0xFF4DD8C8);
  static const amber = Color(0xFFFFB020);
  static const red = Color(0xFFFF5252);
  static const grey = Color(0xFF9AA5B1);
}

class Cmd {
  final String label;
  final String target; // screen id, or "" = just "speak" it (snackbar)
  const Cmd(this.label, this.target);
}

class Btn {
  final String label;
  final String target;
  final bool primary;
  const Btn(this.label, this.target, [this.primary = true]);
}

class Spec {
  final String id;
  final String header;
  final String title;
  final String pill;
  final String pillColor; // teal | amber | red | grey
  final String icon;
  final List<String> lines;
  final String? quoteTitle;
  final String? quote;
  final String? cardTitle;
  final List<String> cardLines;
  final List<List<String>> rows;
  final List<List<String>> steps;
  final String cmdLabel;
  final List<Cmd> cmds;
  final String? demoLabel;
  final List<Cmd> demoCmds;
  final List<Btn> btns;
  final String? footer;
  final String? special; // pin | sample | voice | language | contact | contacts
  const Spec({
    required this.id,
    required this.header,
    this.title = "",
    this.pill = "",
    this.pillColor = "teal",
    this.icon = "wave",
    this.lines = const [],
    this.quoteTitle,
    this.quote,
    this.cardTitle,
    this.cardLines = const [],
    this.rows = const [],
    this.steps = const [],
    this.cmdLabel = "SAY A COMMAND",
    this.cmds = const [],
    this.demoLabel,
    this.demoCmds = const [],
    this.btns = const [],
    this.footer,
    this.special,
  });
}

IconData iconFor(String key) {
  switch (key) {
    case "shield":
      return Icons.shield_outlined;
    case "shieldTick":
      return Icons.verified_user_outlined;
    case "x":
      return Icons.close;
    case "lock":
      return Icons.lock_outline;
    case "micOff":
      return Icons.mic_off_outlined;
    case "camOff":
      return Icons.no_photography_outlined;
    case "wifiOff":
      return Icons.wifi_off_outlined;
    case "doc":
      return Icons.description_outlined;
    case "docSearch":
      return Icons.find_in_page_outlined;
    case "cube":
      return Icons.view_in_ar_outlined;
    case "person":
      return Icons.person_outline;
    case "personPlus":
      return Icons.person_add_alt_1_outlined;
    case "personTick":
      return Icons.how_to_reg_outlined;
    case "handset":
      return Icons.phone_in_talk_outlined;
    case "exit":
      return Icons.exit_to_app;
    case "tick":
      return Icons.check;
    case "scene":
      return Icons.landscape_outlined;
    default:
      return Icons.graphic_eq;
  }
}

Color pillColorFor(String key) {
  switch (key) {
    case "amber":
      return AE.amber;
    case "red":
      return AE.red;
    case "grey":
      return AE.grey;
    default:
      return AE.accent;
  }
}

class AssistingEyeApp extends StatefulWidget {
  const AssistingEyeApp({super.key});
  @override
  State<AssistingEyeApp> createState() => _AssistingEyeAppState();
}

class _AssistingEyeAppState extends State<AssistingEyeApp> {
  String language = "English";

  @override
  void initState() {
    super.initState();
    language = appState.language;
    appState.addListener(_onStateChanged);
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() => language = appState.language);
  }

  @override
  void dispose() {
    appState.removeListener(_onStateChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final routes = <String, WidgetBuilder>{
      "/all": (c) => const AllScreensPage(),
      "/trusted-contacts": (c) => const TrustedContactsScreen(),
    };
    for (final s in kScreens) {
      routes["/${s.id}"] = (c) => ScreenPage(
        spec: s,
        language: language,
        onLanguage: (v) => appState.setLanguage(v),
      );
    }
    return MaterialApp(
      title: "Assisting Eye",
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: AE.bg,
        colorScheme: const ColorScheme.dark(primary: AE.accent),
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(appState.textScale),
        ),
        child: child!,
      ),
      initialRoute: "/01",
      routes: routes,
    );
  }
}

class AllScreensPage extends StatelessWidget {
  const AllScreensPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AE.bg,
      appBar: AppBar(
        backgroundColor: AE.bg,
        title: const Text("All screens — tap to open"),
      ),
      body: Column(
        children: [
          ListTile(
            tileColor: AE.cardDark,
            leading: const CircleAvatar(
              backgroundColor: AE.accent,
              child: Icon(Icons.contacts, color: Colors.black),
            ),
            title: const Text(
              "Trusted Contacts (Firestore CRUD)",
              style:
              TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              "Create, read, search, filter, update & delete",
              style: TextStyle(color: AE.accentText, fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right, color: AE.accent),
            onTap: () async {
              await _ensureSignedIn();
              if (!context.mounted) return;
              Navigator.pushNamed(context, "/trusted-contacts");
            },
          ),
          Expanded(
            child: ListView.builder(
              itemCount: kScreens.length,
              itemBuilder: (c, i) {
                final s = kScreens[i];
                final name = s.title.isEmpty ? s.pill : s.title;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AE.card,
                    child: Text(s.id,
                        style: const TextStyle(color: AE.accent, fontSize: 13)),
                  ),
                  title: Text(name, style: const TextStyle(color: Colors.white)),
                  subtitle: Text("${s.id} — ${s.header}",
                      style: const TextStyle(color: AE.grey, fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right, color: AE.grey),
                  onTap: () => Navigator.pushNamed(context, "/${s.id}"),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------
// All 44 screens, in Figma order. Lines starting with "## " render as
// small-caps section headings.
// ------------------------------------------------------------------
const List<Spec> kScreens = [
  Spec(
    id: "01",
    header: "VOICE ASSISTANT",
    title: "Privacy & permissions",
    pill: "PERMISSIONS OFF",
    icon: "shield",
    lines: [
      "You stay in control. The app asks before it uses your mic or camera.",
      "## CHOOSE WITHOUT SEEING THE SCREEN",
      "Use your screen reader or device voice control when the phone's permission prompt appears. You can change access later in phone settings.",
    ],
    rows: [
      [
        "Microphone",
        "Used for voice login and spoken commands. Listening starts only after permission and is clearly announced by voice."
      ],
      [
        "Camera",
        "Used only when you request a visual feature: Read text, describe surroundings, or identify an object. Camera stays off otherwise."
      ],
    ],
    footer: "The app explains each permission aloud.",
    cmds: [Cmd("Continue to voice setup", "02")],
  ),
  Spec(
    id: "02",
    header: "VOICE SECURITY",
    title: "Set up Voice ID",
    pill: "VOICE SETUP READY",
    icon: "shield",
    lines: [
      "Let's set up your voice.",
      "I'll speak each step and guide you. No need to find a button.",
    ],
    cmdLabel: "SAY ONE OF THESE",
    cmds: [
      Cmd("Start voice setup", "03"),
      Cmd("Repeat instructions", ""),
      Cmd("Use PIN instead", "07"),
    ],
    footer: "Voice ID is optional; PIN backup remains available.",
  ),
  Spec(
    id: "03",
    header: "VOICE SECURITY",
    title: "Set up Voice ID",
    pill: "SAMPLE 1 OF 3",
    icon: "wave",
    lines: ["Listen, then repeat this phrase:"],
    quote: "I am ready to sign in with my voice.",
    footer: "The app speaks progress and recording status aloud.",
    special: "sample",
  ),
  Spec(
    id: "04",
    header: "VOICE SECURITY",
    pill: "VOICE ID READY",
    icon: "shieldTick",
    lines: [
      "Voice ID setup complete.",
      "Voice sign-in is ready for next time.",
      "Your manual PIN backup remains available.",
    ],
    cmds: [
      Cmd("Go to sign-in", "05"),
      Cmd("Use PIN", "07"),
    ],
    footer: "Success is spoken aloud and confirmed by gentle vibration.",
  ),
  Spec(
    id: "05",
    header: "VOICE SECURITY",
    icon: "wave",
    lines: [
      "Listening for your voice ID...",
      "Speak your passphrase.",
    ],
    special: "voice",
  ),
  Spec(
    id: "06",
    header: "VOICE SECURITY",
    title: "Voice ID check",
    pill: "VOICE ID NOT VERIFIED",
    pillColor: "amber",
    icon: "shield",
    lines: [
      "I couldn't verify your voice.",
      "Try again in a quiet place, or use PIN backup.",
      "Speak naturally and stay close to the mic.",
    ],
    cmds: [
      Cmd("Retry voice login", "05"),
      Cmd("Use manual PIN", "07"),
      Cmd("Help", "22"),
    ],
    footer: "Help is available through the screen reader.",
  ),
  Spec(
    id: "07",
    header: "VOICE ASSISTANT",
    title: "Manual PIN backup",
    pill: "SECURE PIN ENTRY",
    icon: "lock",
    lines: [
      "Use your screen reader to enter your PIN.",
      "Digits stay masked. Entry count is announced.",
      "Swipe to focus a key; double-tap to enter it.",
      "If spoken digits may be overheard, use headphones.",
      "After 4 digits, verification starts automatically.",
    ],
    footer:
    "First time you enter a PIN, it becomes your PIN. After that, only that PIN signs you in.",
    special: "pin",
  ),
  Spec(
    id: "08",
    header: "VOICE SECURITY",
    title: "PIN not verified",
    pill: "PIN NOT ACCEPTED",
    pillColor: "amber",
    icon: "x",
    lines: [
      "That PIN didn't match.",
      "Your PIN stays hidden.",
      "Try again with your screen reader, or switch to voice sign-in.",
    ],
    cmds: [
      Cmd("Try PIN again", "07"),
      Cmd("Use voice sign-in", "05"),
      Cmd("Help", "22"),
    ],
    footer: "The error is spoken aloud; no PIN digits are repeated.",
  ),
  Spec(
    id: "09",
    header: "VOICE SECURITY",
    pill: "PIN VERIFIED",
    icon: "shieldTick",
    lines: [
      "PIN accepted.",
      "You're signed in.",
      "Opening your dashboard now.",
    ],
    cmds: [Cmd("Continue to dashboard", "12")],
    footer:
    "Your PIN stays hidden from the screen. Sign-in is announced aloud; no tap is needed.",
  ),
  Spec(
    id: "10",
    header: "VOICE SECURITY",
    pill: "VOICE ID VERIFIED",
    icon: "shieldTick",
    lines: [
      "You're signed in.",
      "Your dashboard is ready.",
      "The app will open it after this message.",
    ],
    cmds: [Cmd("Continue to dashboard", "12")],
    footer:
    "A spoken message and gentle vibration confirm sign-in. No tap is needed to continue.",
  ),
  Spec(
    id: "11",
    header: "VOICE ASSISTANT",
    title: "Quick start guide",
    pill: "GUIDE · SPEAKING",
    icon: "wave",
    lines: [
      "Use your voice to control the app.",
      "I'll read these tips aloud.",
    ],
    steps: [
      [
        "1",
        "Say a feature name",
        "Read text · Describe surroundings · Identify an object"
      ],
      [
        "2",
        "Follow the guidance",
        "Listen for spoken prompts and gentle vibration cues."
      ],
      [
        "3",
        "Control it by voice",
        "Say “Repeat,” “Help,” or “Stop listening.”"
      ],
    ],
    cmds: [
      Cmd("Repeat", ""),
      Cmd("Help", "22"),
      Cmd("Start assistant", "12"),
    ],
    footer: "No buttons to find—just speak your choice.",
  ),
  Spec(
    id: "12",
    header: "VOICE ASSISTANT",
    title: "Welcome back",
    pill: "VOICE CONTROL ON",
    icon: "wave",
    lines: [
      "I'm listening.",
      "Say what you need—no tapping required.",
    ],
    cmdLabel: "YOU CAN SAY",
    cmds: [
      Cmd("Read text", "13"),
      Cmd("Describe surroundings", "16"),
      Cmd("Identify an object", "18"),
      Cmd("Help", "22"),
      Cmd("Stop listening", "26"),
      Cmd("Recent activity", "25"),
      Cmd("My profile", "32"),
      Cmd("Emergency help", "37"),
      Cmd("Accessibility settings", "23"),
    ],
    footer:
    "Say “Help” for more options. Say “Stop listening” to pause voice control. All options should also be screen-reader accessible.",
  ),
  Spec(
    id: "13",
    header: "VOICE ASSISTANT",
    title: "Read text",
    pill: "SCANNING FOR TEXT",
    icon: "doc",
    lines: [
      "Point your camera at text.",
      "Move slowly. I'll find it and read it aloud.",
      "Voice and gentle vibration guide you.",
    ],
    footer: "Camera starts only after permission.",
    special: "cameraOcr",
  ),
  Spec(
    id: "14",
    header: "VOICE ASSISTANT",
    title: "Read text",
    pill: "TEXT FOUND · SPEAKING",
    icon: "wave",
    lines: ["Reading text aloud."],
    cardTitle: "TEXT DETECTED",
    cardLines: [
      "LIBRARY HOURS",
      "Monday to Saturday",
      "9:00 AM to 6:00 PM",
      "This text is also read aloud.",
    ],
    cmdLabel: "YOU CAN SAY",
    cmds: [
      Cmd("Repeat", ""),
      Cmd("Pause", "26"),
      Cmd("Read next", "13"),
      Cmd("Stop", "12"),
    ],
    footer:
    "Ask the assistant to repeat or explain any line. No screen buttons are needed.",
  ),
  Spec(
    id: "15",
    header: "VOICE ASSISTANT",
    title: "Read text",
    pill: "NO TEXT FOUND",
    pillColor: "amber",
    icon: "docSearch",
    lines: [
      "I didn't find text yet.",
      "Move the phone slowly over the page. More light may help.",
      "I'll guide you by voice and vibration.",
    ],
    cmds: [
      Cmd("Scan again", "13"),
      Cmd("Repeat instructions", ""),
      Cmd("Stop", "12"),
    ],
    footer: "No buttons to find; just speak your choice.",
  ),
  Spec(
    id: "16",
    header: "VOICE ASSISTANT",
    title: "Describe surroundings",
    pill: "SCENE SCAN ACTIVE",
    icon: "scene",
    lines: [
      "I'll describe what's nearby.",
      "Move your phone slowly to scan the scene.",
      "Voice and gentle vibration guide you.",
    ],
    footer: "Use a cane or mobility aid for safe navigation.",
    special: "cameraScene",
  ),
  Spec(
    id: "17",
    header: "VOICE ASSISTANT",
    title: "Scene description",
    pill: "DESCRIBING SCENE",
    icon: "wave",
    lines: ["Here's what I detected."],
    cardTitle: "SCENE DESCRIPTION",
    cardLines: [
      "The camera view includes a table with a cup, a chair, and a window.",
      "This description is being read aloud.",
    ],
    cmdLabel: "YOU CAN SAY",
    cmds: [
      Cmd("More detail", ""),
      Cmd("Describe again", "16"),
      Cmd("Stop", "12"),
    ],
    footer:
    "Descriptions may miss things; don't rely on them for safe navigation.",
  ),
  Spec(
    id: "18",
    header: "VOICE ASSISTANT",
    title: "Identify an object",
    pill: "OBJECT SCAN ACTIVE",
    icon: "cube",
    lines: [
      "Move your phone slowly.",
      "I'll announce when I find an object.",
      "Voice and gentle vibration guide you.",
    ],
    footer: "Don't rely on identifications for safety.",
    special: "cameraObject",
  ),
  Spec(
    id: "19",
    header: "VOICE ASSISTANT",
    title: "Object identified",
    pill: "POSSIBLE MATCH · SPEAKING",
    icon: "wave",
    lines: ["Here's a possible match."],
    cardTitle: "OBJECT IDENTIFICATION",
    cardLines: [
      "Possible match",
      "Reusable water bottle",
      "It appears to have a screw-top lid.",
      "This result is being read aloud.",
    ],
    cmdLabel: "YOU CAN SAY",
    cmds: [
      Cmd("More detail", ""),
      Cmd("Identify another", "18"),
      Cmd("Repeat", ""),
      Cmd("Stop", "12"),
    ],
    footer: "Object matches can be wrong; don't rely on them for safety.",
  ),
  Spec(
    id: "20",
    header: "VOICE ASSISTANT",
    title: "Identify an object",
    pill: "NO CLEAR MATCH",
    pillColor: "amber",
    icon: "cube",
    lines: [
      "I couldn't identify it yet.",
      "Hold the phone toward one item.",
      "Move slowly; better light may help.",
      "I'll guide you by voice and vibration.",
    ],
    cmds: [
      Cmd("Try again", "18"),
      Cmd("More guidance", ""),
      Cmd("Stop", "12"),
    ],
    footer: "Object matches are estimates, not safety guarantees.",
  ),
  Spec(
    id: "21",
    header: "VOICE ASSISTANT",
    title: "Assistant reply",
    pill: "SPEAKING RESPONSE",
    icon: "wave",
    lines: ["Ask another question or say “Repeat.”"],
    quoteTitle: "YOU ASKED",
    quote: "What can you help me with?",
    cardTitle: "ASSISTANT REPLY",
    cardLines: [
      "I can read text, describe what's around you, and identify objects.",
      "This reply is being read aloud.",
    ],
    cmds: [
      Cmd("Ask another question", ""),
      Cmd("Repeat", ""),
      Cmd("Stop listening", "26"),
      Cmd("Go home", "12"),
    ],
    footer: "Voice interaction—no tap-only controls.",
  ),
  Spec(
    id: "22",
    header: "VOICE ASSISTANT",
    title: "Voice Help",
    pill: "HELP MODE · LISTENING",
    icon: "wave",
    lines: [
      "Say a command. No tapping needed.",
      "I'll read these options aloud.",
    ],
    cmdLabel: "VOICE COMMANDS",
    cmds: [
      Cmd("Read text — Read printed words aloud", "13"),
      Cmd("Describe surroundings — Hear what is nearby", "16"),
      Cmd("What is this? — Identify an object in view", "18"),
      Cmd("Repeat that — Hear the last answer again", ""),
      Cmd("Stop listening — Pause voice control", "26"),
      Cmd("Go home — Return to the dashboard", "12"),
    ],
    footer: "Say “Help” anytime to hear this guide again.",
  ),
  Spec(
    id: "23",
    header: "VOICE ASSISTANT",
    title: "Accessibility settings",
    pill: "VOICE SETTINGS ON",
    icon: "wave",
    lines: [
      "Say a setting and the value you want.",
      "I'll announce each change aloud.",
    ],
    rows: [
      ["Spoken responses", "On"],
      ["Speech speed", "Normal"],
      ["App language", "English"],
      ["Vibration guidance", "On"],
      ["Text size", "Large"],
    ],
    cmdLabel: "TRY SAYING",
    cmds: [
      Cmd("Speech speed faster", ""),
      Cmd("Language Urdu", "24"),
      Cmd("Vibration off", ""),
      Cmd("Save settings", "12"),
      Cmd("Cancel", "12"),
    ],
    footer: "No tap-only controls. The app speaks each option.",
  ),
  Spec(
    id: "24",
    header: "VOICE ASSISTANT",
    title: "Language & voice",
    pill: "VOICE SETTINGS READY",
    icon: "wave",
    lines: [
      "Choose the language you prefer.",
      "I'll speak a sample before you confirm.",
    ],
    footer: "The new language is confirmed aloud.",
    special: "language",
  ),
  Spec(
    id: "25",
    header: "VOICE ASSISTANT",
    title: "Recent activity",
    pill: "HISTORY · READY",
    icon: "wave",
    lines: ["Say “Read latest” to hear a result."],
    rows: [
      ["LATEST · READ TEXT", "Library opening hours"],
      ["PREVIOUS · SCENE DESCRIPTION", "Table, cup, and chair"],
      ["EARLIER · OBJECT IDENTIFICATION", "Possible reusable bottle"],
    ],
    cmdLabel: "VOICE COMMANDS",
    cmds: [
      Cmd("Read latest", "14"),
      Cmd("Read previous", "17"),
      Cmd("Clear history", ""),
      Cmd("Go home", "12"),
    ],
    footer:
    "The app reads this list aloud; no taps needed. I'll ask before clearing your history.",
  ),
  Spec(
    id: "26",
    header: "VOICE ASSISTANT",
    title: "Voice control paused",
    pill: "NOT LISTENING",
    pillColor: "grey",
    icon: "micOff",
    lines: [
      "You paused listening.",
      "The microphone is off. No voice is being captured.",
      "Use your screen reader to choose what's next.",
    ],
    btns: [
      Btn("Resume voice control", "27"),
      Btn("Return to dashboard", "12", false),
    ],
    footer: "Both options are available to TalkBack/VoiceOver.",
  ),
  Spec(
    id: "27",
    header: "VOICE ASSISTANT",
    pill: "VOICE CONTROL ON",
    icon: "wave",
    lines: [
      "I'm listening again.",
      "Say what you need—no tap required.",
    ],
    cmdLabel: "TRY SAYING",
    cmds: [
      Cmd("Read text", "13"),
      Cmd("Help", "22"),
      Cmd("Stop listening", "26"),
    ],
    footer: "A short tone or gentle vibration confirms listening resumed.",
  ),
  Spec(
    id: "28",
    header: "VOICE ASSISTANT",
    title: "Let's try that again",
    pill: "COMMAND NOT HEARD",
    pillColor: "amber",
    icon: "wave",
    lines: [
      "I didn't catch that.",
      "Try repeating or rephrasing your request. You can also ask for help.",
    ],
    cmds: [
      Cmd("Repeat instructions", ""),
      Cmd("Help", "22"),
      Cmd("Stop listening", "26"),
    ],
    footer: "No tap needed; the app keeps listening for your choice.",
  ),
  Spec(
    id: "29",
    header: "VOICE ASSISTANT",
    title: "Microphone access off",
    pill: "MICROPHONE OFF",
    pillColor: "amber",
    icon: "micOff",
    lines: [
      "I'm not listening.",
      "Microphone access is off, so voice commands won't work until you allow it.",
      "Use your screen reader to choose an option.",
    ],
    btns: [
      Btn("Open microphone settings", ""),
      Btn("Use manual PIN instead", "07", false),
    ],
    footer: "TalkBack/VoiceOver can focus and activate either option.",
  ),
  Spec(
    id: "30",
    header: "VOICE ASSISTANT",
    title: "Camera access off",
    pill: "CAMERA OFF",
    pillColor: "amber",
    icon: "camOff",
    lines: [
      "Camera is not active.",
      "Voice control still works. Read Text, scene description, and object ID need camera access.",
      "Choose an option by voice or screen reader.",
    ],
    btns: [
      Btn("Open camera settings", ""),
      Btn("Go to dashboard", "12", false),
    ],
    footer: "Camera stays off until you grant access.",
  ),
  Spec(
    id: "31",
    header: "VOICE ASSISTANT",
    title: "Connection unavailable",
    pill: "OFFLINE",
    pillColor: "amber",
    icon: "wifiOff",
    lines: [
      "I can't connect right now.",
      "Check Wi-Fi or mobile data, then try again.",
      "Voice features may be unavailable offline.",
    ],
    btns: [
      Btn("Try again", "12"),
      Btn("Open network settings", "", false),
    ],
    footer: "TalkBack/VoiceOver can focus and activate these options.",
  ),
  Spec(
    id: "32",
    header: "VOICE ASSISTANT",
    title: "Your profile",
    pill: "PROFILE READY",
    icon: "person",
    lines: ["Your settings, read aloud and changed by voice."],
    rows: [
      ["Sign-in", "Voice ID and manual PIN backup"],
      ["Language & voice", "Choose English or Urdu by voice"],
      ["Emergency contact", "Review or change your trusted contact"],
      ["Accessibility", "Speech speed, text size, vibration"],
    ],
    cmds: [
      Cmd("Change language", "24"),
      Cmd("Manage trusted contact", "38"),
      Cmd("Accessibility settings", "23"),
      Cmd("Sign out", "33"),
      Cmd("Go home", "12"),
    ],
    footer: "The app confirms before signing you out.",
  ),
  Spec(
    id: "33",
    header: "VOICE ASSISTANT",
    title: "Confirm sign out",
    pill: "SIGN OUT PENDING",
    pillColor: "amber",
    icon: "exit",
    lines: [
      "Do you want to sign out?",
      "You'll return to voice sign-in. The microphone turns off after sign-out.",
    ],
    cmds: [
      Cmd("Sign out", "34"),
      Cmd("Stay signed in", "12"),
    ],
    footer: "No change happens until you confirm by voice.",
  ),
  Spec(
    id: "34",
    header: "VOICE ASSISTANT",
    pill: "SIGNED OUT",
    pillColor: "grey",
    icon: "exit",
    lines: [
      "You're signed out.",
      "The microphone is off. I'm not listening.",
      "Use your screen reader to sign in again.",
    ],
    btns: [
      Btn("Start voice sign-in", "05"),
      Btn("Use manual PIN", "07", false),
    ],
    footer: "Focus and activate options with TalkBack/VoiceOver.",
  ),
  Spec(
    id: "35",
    header: "VOICE SECURITY",
    title: "Forgot your PIN?",
    pill: "PIN RECOVERY",
    icon: "lock",
    lines: [
      "Your PIN stays private.",
      "For security, don't say your PIN aloud.",
      "If Voice ID works, sign in and change your PIN in Accessibility Settings.",
    ],
    btns: [
      Btn("Start voice sign-in", "05"),
      Btn("Get account recovery help", "36", false),
      Btn("Return to PIN entry", "07", false),
    ],
    footer: "Use TalkBack/VoiceOver to navigate these options.",
  ),
  Spec(
    id: "36",
    header: "VOICE SECURITY",
    title: "Account recovery help",
    pill: "SECURE RECOVERY",
    icon: "lock",
    lines: [
      "We'll help you regain access.",
      "For your security, identity must be verified before a PIN can be reset.",
      "Never share your PIN or passphrase. Support should never ask you to say it aloud.",
    ],
    steps: [
      ["1", "Try Voice ID if it's set up.", "It can be used instead of the PIN."],
      [
        "2",
        "If needed, contact official support.",
        "Use the verified support details for this app."
      ],
    ],
    btns: [
      Btn("Try Voice ID", "05"),
      Btn("Open official support", "", false),
    ],
    footer: "Navigate actions with TalkBack/VoiceOver.",
  ),
  Spec(
    id: "37",
    header: "EMERGENCY HELP",
    title: "Emergency help",
    pill: "SOS VOICE READY",
    pillColor: "red",
    icon: "handset",
    lines: [
      "Need help?",
      "Say “Call my trusted contact.”",
      "I'll ask you to confirm before calling.",
    ],
    cmdLabel: "VOICE COMMANDS",
    cmds: [
      Cmd("Call my trusted contact", "41"),
      Cmd("Share my location", ""),
      Cmd("Add a trusted contact", "38"),
      Cmd("Cancel", "12"),
    ],
    footer:
    "Location is shared only if you request it. This contacts your saved person, not emergency services.",
  ),
  Spec(
    id: "38",
    header: "EMERGENCY HELP",
    title: "Add trusted contact",
    pill: "CONTACT NOT ADDED",
    icon: "personPlus",
    lines: [
      "Choose someone you trust.",
      "Type their name and phone number. A call is always confirmed first.",
    ],
    footer:
    "Your contact is saved only on this phone. Location is shared only if you ask for it.",
    special: "contact",
  ),
  Spec(
    id: "39",
    header: "EMERGENCY HELP",
    title: "Confirm contact",
    pill: "REVIEW CONTACT",
    icon: "person",
    lines: [
      "Is this the right person?",
      "Listen to the details, then choose by voice.",
    ],
    cardTitle: "SELECTED CONTACT",
    cardLines: [
      "Contact name",
      "Phone number selected",
      "I'll read the saved name and number aloud.",
      "No call or location share starts at this step.",
    ],
    cmds: [
      Cmd("Confirm contact", "40"),
      Cmd("Choose another", "38"),
      Cmd("Cancel", "12"),
    ],
    footer: "Only a confirmed contact can be used for SOS.",
  ),
  Spec(
    id: "40",
    header: "EMERGENCY HELP",
    pill: "CONTACT SAVED",
    icon: "personTick",
    lines: [
      "Trusted contact saved.",
      "They're ready to call if you ask for SOS.",
      "Calls are confirmed before they start.",
    ],
    cmds: [
      Cmd("Emergency help", "37"),
      Cmd("Go home", "12"),
    ],
    footer: "Location is shared only if you request it.",
  ),
  Spec(
    id: "41",
    header: "EMERGENCY HELP",
    title: "Confirm SOS call",
    pill: "CALL NOT PLACED",
    pillColor: "amber",
    icon: "handset",
    lines: [
      "Ready to call your saved trusted contact?",
      "I'll say the contact's name before calling.",
    ],
    cmds: [
      Cmd("Confirm call", "42"),
      Cmd("Cancel", "12"),
      Cmd("Share location", ""),
    ],
    footer: "No call or location share starts without your choice.",
  ),
  Spec(
    id: "42",
    header: "EMERGENCY HELP",
    title: "SOS call",
    pill: "CALL IN PROGRESS",
    pillColor: "red",
    icon: "handset",
    lines: [
      "Calling your trusted contact.",
      "I'll tell you when the call connects.",
      "Speak clearly when they answer.",
    ],
    cmdLabel: "VOICE COMMANDS",
    cmds: [
      Cmd("End call", "43"),
      Cmd("Share my location", ""),
    ],
    footer: "Location is not shared unless you request and confirm it.",
  ),
  Spec(
    id: "43",
    header: "EMERGENCY HELP",
    title: "Call ended",
    pill: "CALL ENDED",
    icon: "handset",
    lines: [
      "Do you need more help?",
      "I won't assume everything is okay.",
    ],
    cmds: [
      Cmd("Call again", "41"),
      Cmd("I'm safe", "12"),
      Cmd("Help", "22"),
    ],
    footer: "If danger remains, contact local emergency services.",
  ),
  Spec(
    id: "44",
    header: "VOICE ASSISTANT",
    pill: "SESSION COMPLETE",
    pillColor: "grey",
    icon: "tick",
    lines: [
      "You're all set.",
      "Voice control is off. I'm no longer listening.",
      "Thank you for using Voice Assistant.",
    ],
    btns: [
      Btn("Start again", "05"),
      Btn("Close app", "01", false),
    ],
    footer: "Use TalkBack/VoiceOver to select an option.",
  ),
];

// ------------------------------------------------------------------
// Rendering
// ------------------------------------------------------------------

void goTo(BuildContext context, String target) {
  if (target.isEmpty) return;
  if (target == "02") {
    unawaited(appState.requestPermissions());
  }
  Navigator.pushNamed(context, "/$target");
}

void speakSnack(BuildContext context, String label) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text("Speaking: “$label”"),
      backgroundColor: AE.card,
      duration: const Duration(seconds: 2),
    ),
  );
}

class ScreenPage extends StatefulWidget {
  final Spec spec;
  final String language;
  final ValueChanged<String> onLanguage;
  const ScreenPage({
    super.key,
    required this.spec,
    required this.language,
    required this.onLanguage,
  });
  @override
  State<ScreenPage> createState() => _ScreenPageState();
}

class _ScreenPageState extends State<ScreenPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = widget.spec;
      if (s.special == "contacts" ||
          s.special == "cameraOcr" ||
          s.special == "cameraScene" ||
          s.special == "cameraObject") {
        return;
      }
      final text = [
        if (s.title.isNotEmpty) s.title,
        if (s.lines.isNotEmpty) s.lines.first,
      ].join(". ");
      appState.speak(text);
      appState.buzz();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.spec;
    switch (s.special) {
      case "pin":
        return PinScreen(spec: s);
      case "sample":
        return SampleScreen(spec: s);
      case "voice":
        return VoiceLoginScreen(spec: s);
      case "language":
        return LanguageScreen(
            spec: s, language: widget.language, onLanguage: widget.onLanguage);
      case "contact":
        return ContactAddScreen(spec: s);
      case "contacts":
        return const TrustedContactsScreen();
      case "cameraOcr":
        return const CameraCaptureScreen(
            mode: "ocr", title: "Read text", pill: "SCANNING FOR TEXT");
      case "cameraScene":
        return const CameraCaptureScreen(
            mode: "scene",
            title: "Describe surroundings",
            pill: "SCENE SCAN ACTIVE");
      case "cameraObject":
        return const CameraCaptureScreen(
            mode: "object",
            title: "Identify an object",
            pill: "OBJECT SCAN ACTIVE");
      default:
        return Scaffold(
          backgroundColor: AE.bg,
          appBar: AppBar(
            backgroundColor: AE.bg,
            title: Text(s.title.isEmpty ? s.pill : s.title),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                s.header,
                style: const TextStyle(
                  color: AE.accentText,
                  fontSize: 12,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              ...s.lines.map((line) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  line.startsWith("## ") ? line.substring(3) : line,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: line.startsWith("## ") ? 14 : 16,
                    fontWeight: line.startsWith("## ")
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              )),
              const SizedBox(height: 16),
              ...s.cmds.map((cmd) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ElevatedButton(
                  onPressed: () {
                    if (cmd.target.isEmpty) {
                      speakSnack(context, cmd.label);
                    } else {
                      goTo(context, cmd.target);
                    }
                  },
                  child: Text(cmd.label),
                ),
              )),
              ...s.btns.map((btn) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(
                  onPressed: () {
                    if (btn.target.isEmpty) {
                      speakSnack(context, btn.label);
                    } else {
                      goTo(context, btn.target);
                    }
                  },
                  child: Text(btn.label),
                ),
              )),
            ],
          ),
        );
    }
  }
}

class PinScreen extends StatelessWidget {
  final Spec spec;
  const PinScreen({super.key, required this.spec});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AE.bg,
      appBar: AppBar(backgroundColor: AE.bg, title: Text(spec.title)),
      body: Center(
        child: ElevatedButton(
          onPressed: () => goTo(context, "12"),
          child: const Text("Continue to dashboard"),
        ),
      ),
    );
  }
}

class SampleScreen extends StatelessWidget {
  final Spec spec;
  const SampleScreen({super.key, required this.spec});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AE.bg,
      appBar: AppBar(backgroundColor: AE.bg, title: Text(spec.title)),
      body: Center(
        child: ElevatedButton(
          onPressed: () => goTo(context, "04"),
          child: const Text("Complete sample"),
        ),
      ),
    );
  }
}

class VoiceLoginScreen extends StatelessWidget {
  final Spec spec;
  const VoiceLoginScreen({super.key, required this.spec});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AE.bg,
      appBar: AppBar(backgroundColor: AE.bg, title: const Text("Voice Sign-In")),
      body: Center(
        child: ElevatedButton(
          onPressed: () => goTo(context, "12"),
          child: const Text("Continue to dashboard"),
        ),
      ),
    );
  }
}

class LanguageScreen extends StatelessWidget {
  final Spec spec;
  final String language;
  final ValueChanged<String> onLanguage;
  const LanguageScreen({
    super.key,
    required this.spec,
    required this.language,
    required this.onLanguage,
  });
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AE.bg,
      appBar: AppBar(backgroundColor: AE.bg, title: Text(spec.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          RadioListTile<String>(
            title: const Text("English"),
            value: "English",
            groupValue: language,
            onChanged: (v) {
              if (v != null) onLanguage(v);
            },
          ),
          RadioListTile<String>(
            title: const Text("Urdu"),
            value: "Urdu",
            groupValue: language,
            onChanged: (v) {
              if (v != null) onLanguage(v);
            },
          ),
        ],
      ),
    );
  }
}

class ContactAddScreen extends StatelessWidget {
  final Spec spec;
  const ContactAddScreen({super.key, required this.spec});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AE.bg,
      appBar: AppBar(backgroundColor: AE.bg, title: Text(spec.title)),
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            await _ensureSignedIn();
            if (!context.mounted) return;
            Navigator.pushNamed(context, "/trusted-contacts");
          },
          child: const Text("Open Trusted Contacts Manager"),
        ),
      ),
    );
  }
}
