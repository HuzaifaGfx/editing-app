/// Image to Text (OCR) — ML Kit on-device text recognition.
///
/// Pick a photo (gallery or camera) and the bundled Latin text
/// recogniser reads the English text in it. Offline-first: the bundled
/// model works immediately with no first-use download.
///
/// Honest limit: ML Kit's Latin script recogniser reads English (and
/// other Latin-script) text only — it does not support Urdu/Arabic
/// script. The page says so, instead of failing silently on Urdu.
///
/// Wiring (coordinator): push [OcrScreen]; it owns picking,
/// recognition and copying. Nothing is uploaded anywhere.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import 'design_system.dart';

class OcrScreen extends StatefulWidget {
  const OcrScreen({super.key});

  @override
  State<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends State<OcrScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _recognizer =
      TextRecognizer(script: TextRecognitionScript.latin);

  XFile? _image;
  String? _text;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _recognizer.close();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null || !mounted) return;
    setState(() {
      _image = picked;
      _text = null;
      _error = null;
      _busy = true;
    });
    await _recognize(picked);
  }

  Future<void> _recognize(XFile image) async {
    try {
      final result = await _recognizer.processImage(
        InputImage.fromFilePath(image.path),
      );
      if (!mounted) return;
      setState(() {
        _text = result.text;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not read the text: $e';
        _busy = false;
      });
    }
  }

  Future<void> _copy() async {
    final text = _text;
    if (text == null || text.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard')),
    );
  }

  void _clear() {
    setState(() {
      _image = null;
      _text = null;
      _error = null;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final image = _image;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Image to Text'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(QalamDesign.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (image == null) ...[
                const SizedBox(height: QalamDesign.space24),
                Icon(
                  Icons.document_scanner_rounded,
                  size: 64,
                  color: QalamDesign.accent,
                ),
                const SizedBox(height: QalamDesign.space16),
                const Text(
                  'Turn a photo into text',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: QalamDesign.space8),
                Text(
                  'Pick a photo of printed or handwritten English text — '
                  'the text is read on your device, nothing is uploaded.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: QalamDesign.muted(context),
                  ),
                ),
                const SizedBox(height: QalamDesign.space24),
                QalamPrimaryButton(
                  label: 'Choose from gallery',
                  icon: Icons.photo_library_outlined,
                  onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                ),
                const SizedBox(height: QalamDesign.space8),
                QalamSecondaryButton(
                  label: 'Take a photo',
                  icon: Icons.photo_camera_outlined,
                  onPressed: _busy ? null : () => _pick(ImageSource.camera),
                ),
              ] else ...[
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      QalamDesign.radiusLarge,
                    ),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.file(
                    File(image.path),
                    height: 280,
                    width: double.infinity,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: QalamDesign.space16),
                if (_busy)
                  const Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                      SizedBox(width: QalamDesign.space12),
                      Text(
                        'Reading text…',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  )
                else if (_error != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _error!,
                        style: TextStyle(color: QalamDesign.danger),
                      ),
                      const SizedBox(height: QalamDesign.space12),
                      QalamSecondaryButton(
                        label: 'Try again',
                        onPressed: () {
                          setState(() {
                            _error = null;
                            _busy = true;
                          });
                          _recognize(image);
                        },
                      ),
                    ],
                  )
                else if (_text != null && _text!.trim().isEmpty)
                  Text(
                    'No text found in this photo. Try a clearer, '
                    'well-lit photo.',
                    style: TextStyle(color: QalamDesign.muted(context)),
                  )
                else if (_text != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Recognised text',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: QalamDesign.space8),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(
                            QalamDesign.space16,
                          ),
                          child: SelectableText(
                            _text!,
                            style: const TextStyle(fontSize: 14, height: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: QalamDesign.space16),
                      QalamPrimaryButton(
                        label: 'Copy text',
                        icon: Icons.copy_rounded,
                        onPressed: _copy,
                      ),
                    ],
                  ),
                const SizedBox(height: QalamDesign.space8),
                QalamSecondaryButton(
                  label: 'Choose another image',
                  icon: Icons.refresh_rounded,
                  onPressed: _busy ? null : _clear,
                ),
              ],
              const SizedBox(height: QalamDesign.space24),
              Text(
                'English text only — ML Kit does not support Urdu text.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: QalamDesign.muted(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
