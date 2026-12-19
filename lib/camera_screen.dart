import "package:camera/camera.dart";
import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart";
import "package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart";
import "package:permission_handler/permission_handler.dart";

import "app_state.dart";
import "main.dart" show AE;

// Real camera capture screen used by Read text (13), Describe (16) and
// Identify (18). OCR and image labelling run on-device with ML Kit.
// First use downloads the on-device model once (needs internet once).
class CameraCaptureScreen extends StatefulWidget {
  final String mode; // "ocr" | "scene" | "object"
  final String title;
  final String pill;
  const CameraCaptureScreen({
    super.key,
    required this.mode,
    required this.title,
    required this.pill,
  });
  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  CameraController? _controller;
  bool _ready = false;
  bool _busy = false;
  bool _flash = false;
  String _error = "";

  @override
  void initState() {
    super.initState();
    _startCamera();
  }

  Future<void> _startCamera() async {
    try {
      if (!kIsWeb) {
        final status = await Permission.camera.request();
        if (!status.isGranted) {
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, "/30");
          return;
        }
      }
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw Exception("No camera found");
      final back = cameras.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await _controller!.initialize();
      if (!mounted) return;
      setState(() => _ready = true);
      await appState.speak(
          "${widget.title}. Point your camera, then tap the capture button.");
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = "Camera could not start. $e");
    }
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      _flash = !_flash;
      await _controller!
          .setFlashMode(_flash ? FlashMode.torch : FlashMode.off);
      setState(() {});
    } catch (_) {}
  }

  Future<void> _capture() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = "";
    });
    try {
      final photo = await _controller!.takePicture();

      if (kIsWeb) {
        await _handleWebFallback(photo);
        return;
      }

      final input = InputImage.fromFilePath(photo.path);
      if (widget.mode == "ocr") {
        await _runOcr(input);
      } else if (widget.mode == "scene") {
        await _runScene(input);
      } else {
        await _runObject(input);
      }
    } catch (e) {
      if (mounted) setState(() => _error = "Could not process the photo. $e");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleWebFallback(XFile photo) async {
    const msg =
        "On-device ML Kit is not supported in Chrome. Run on Android or iOS for live OCR and image labelling.";
    if (widget.mode == "ocr") {
      appState.lastReadText = "Sample text (Web preview — use Android for real OCR)";
      await appState.addHistory("Read text", appState.lastReadText, "14");
      await appState.speak(msg);
      if (mounted) Navigator.pushNamed(context, "/14");
    } else if (widget.mode == "scene") {
      appState.lastDescription =
      "Web preview: camera captured (${photo.name}). Use Android for scene description.";
      await appState.addHistory(
          "Scene description", appState.lastDescription, "17");
      await appState.speak(msg);
      if (mounted) Navigator.pushNamed(context, "/17");
    } else {
      appState.lastObject = "Web preview object";
      appState.lastObjectConfidence = 0.0;
      await appState.addHistory(
          "Object identification", "Web preview (${photo.name})", "19");
      await appState.speak(msg);
      if (mounted) Navigator.pushNamed(context, "/19");
    }
  }

  Future<void> _runOcr(InputImage input) async {
    final recognizer =
    TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(input);
      final text = result.text.trim();
      if (text.isEmpty) {
        await appState.speak("No text found. Please try again.");
        if (mounted) Navigator.pushNamed(context, "/15");
        return;
      }
      appState.lastReadText = text;
      await appState.addHistory("Read text",
          text.split("\n").firstWhere((l) => l.trim().isNotEmpty,
              orElse: () => "Text"), "14");
      await appState.speak("Found text: $text");
      if (mounted) Navigator.pushNamed(context, "/14");
    } finally {
      await recognizer.close();
    }
  }

  Future<void> _runScene(InputImage input) async {
    final labeler = ImageLabeler(
        options: ImageLabelerOptions(confidenceThreshold: 0.5));
    try {
      final labels = await labeler.processImage(input);
      if (labels.isEmpty) {
        await appState.speak(
            "I could not describe this scene. Try again with more light.");
        if (mounted) Navigator.pushNamed(context, "/16");
        return;
      }
      final names = labels.map((l) => l.label).take(5).toList();
      final desc =
          "The camera view includes ${names.join(", ")}.";
      appState.lastDescription = desc;
      await appState.addHistory("Scene description",
          names.join(", "), "17");
      await appState.speak(desc);
      if (mounted) Navigator.pushNamed(context, "/17");
    } finally {
      await labeler.close();
    }
  }

  Future<void> _runObject(InputImage input) async {
    final labeler = ImageLabeler(
        options: ImageLabelerOptions(confidenceThreshold: 0.5));
    try {
      final labels = await labeler.processImage(input);
      if (labels.isEmpty) {
        await appState.speak("I couldn't identify it yet.");
        if (mounted) Navigator.pushNamed(context, "/20");
        return;
      }
      labels.sort((a, b) => b.confidence.compareTo(a.confidence));
      final top = labels.first;
      appState.lastObject = top.label;
      appState.lastObjectConfidence = top.confidence;
      await appState.addHistory(
          "Object identification", "Possible ${top.label}", "19");
      await appState.speak(
          "Possible match: ${top.label}.");
      if (mounted) Navigator.pushNamed(context, "/19");
    } finally {
      await labeler.close();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pushNamed(context, "/12"),
                  ),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      border: Border.all(color: AE.accent),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(widget.pill,
                        style: const TextStyle(
                            color: AE.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    icon: Icon(_flash ? Icons.flash_on : Icons.flash_off,
                        color: Colors.white),
                    onPressed: _toggleFlash,
                  ),
                ],
              ),
            ),
            Expanded(
              child: _error.isNotEmpty
                  ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error,
                      style: const TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center),
                ),
              )
                  : _ready && _controller != null
                  ? Stack(
                fit: StackFit.expand,
                children: [
                  CameraPreview(_controller!),
                  // Corner brackets, like the Figma framing graphic.
                  IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: CustomPaint(
                        painter: _CornerPainter(),
                      ),
                    ),
                  ),
                  if (_busy)
                    Container(
                      color: Colors.black54,
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                                color: AE.accent),
                            SizedBox(height: 16),
                            Text("Processing…",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16)),
                          ],
                        ),
                      ),
                    ),
                ],
              )
                  : const Center(
                  child: CircularProgressIndicator(color: AE.accent)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, "/12"),
                    child: const Text("Cancel",
                        style: TextStyle(color: AE.grey, fontSize: 16)),
                  ),
                  const SizedBox(width: 24),
                  GestureDetector(
                    onTap: _busy ? null : _capture,
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _busy ? AE.grey : AE.accent,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: const Icon(Icons.camera_alt,
                          color: Colors.black, size: 34),
                    ),
                  ),
                  const SizedBox(width: 24),
                  TextButton(
                    onPressed: _busy ? null : _capture,
                    child: const Text("Scan",
                        style: TextStyle(color: AE.accent, fontSize: 16)),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                "Point your camera, then tap the button to scan.",
                style: TextStyle(color: AE.grey, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AE.accent
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    const len = 36.0;
    // Top-left
    canvas.drawLine(const Offset(0, len), Offset.zero, paint);
    canvas.drawLine(Offset.zero, const Offset(len, 0), paint);
    // Top-right
    canvas.drawLine(Offset(size.width - len, 0), Offset(size.width, 0), paint);
    canvas.drawLine(
        Offset(size.width, 0), Offset(size.width, len), paint);
    // Bottom-left
    canvas.drawLine(Offset(0, size.height - len), Offset(0, size.height), paint);
    canvas.drawLine(Offset(0, size.height), Offset(len, size.height), paint);
    // Bottom-right
    canvas.drawLine(Offset(size.width - len, size.height),
        Offset(size.width, size.height), paint);
    canvas.drawLine(Offset(size.width, size.height),
        Offset(size.width, size.height - len), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
