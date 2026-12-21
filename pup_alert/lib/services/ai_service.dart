import 'dart:convert';
import 'dart:ui' as ui;

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

class AIAnalysisResult {
  final String suggestedCategory;
  final String severity; // "Low", "Medium", "High", "Critical / Emergency"
  final double confidence;
  final String reasoning;
  final List<String> detectedKeywords;

  const AIAnalysisResult({
    required this.suggestedCategory,
    required this.severity,
    required this.confidence,
    required this.reasoning,
    required this.detectedKeywords,
  });
}

class AIImageVerificationResult {
  final bool isAcceptable;
  final bool needsMoreContext;
  final double confidence;
  final String detectedSubject;
  final String suggestedCategory;
  final String feedback;
  final String engineUsed;

  const AIImageVerificationResult({
    required this.isAcceptable,
    this.needsMoreContext = false,
    required this.confidence,
    required this.detectedSubject,
    required this.suggestedCategory,
    required this.feedback,
    this.engineUsed = 'PUP-ALERT Vision AI',
  });
}

class AIService {
  // Official 5 PUP-ALERT incident categories
  static const List<String> categories = [
    'Facilities',
    'Maintenance',
    'Safety',
    'Cleanliness',
    'Equipment',
  ];

  // Official keyword sets matching the 5 categories
  static const List<String> safetyKeywords = [
    'hazard',
    'fire',
    'smoke',
    'exposed',
    'slippery',
    'emergency',
    'danger',
    'alarm',
    'lock',
    'gate',
    'security',
    'injury',
    'glass',
    'sharp',
    'knife',
    'threat',
    'fight',
    'unsafe',
    'accident',
    'fall',
    'trip',
    'spark',
    'burn',
    'extinguisher',
    'exit',
  ];

  static const List<String> maintenanceKeywords = [
    'leak',
    'pipe',
    'water',
    'plumbing',
    'electrical',
    'wire',
    'plug',
    'outlet',
    'light',
    'bulb',
    'fan',
    'aircon',
    'ac',
    'broken',
    'damaged',
    'repair',
    'flush',
    'toilet',
    'faucet',
    'sink',
    'drain',
    'clog',
    'clogged',
    'fix',
    'flicker',
    'switch',
    'socket',
    'hinge',
    'paint',
    'crack',
  ];

  static const List<String> cleanlinessKeywords = [
    'trash',
    'garbage',
    'dirty',
    'smell',
    'odor',
    'waste',
    'spill',
    'mess',
    'clutter',
    'restroom',
    'washroom',
    'clean',
    'dust',
    'litter',
    'stain',
    'mud',
    'filthy',
    'unclean',
    'sanitation',
    'bin',
    'mop',
  ];

  static const List<String> equipmentKeywords = [
    'projector',
    'tv',
    'screen',
    'computer',
    'pc',
    'monitor',
    'speaker',
    'mic',
    'microphone',
    'lab',
    'printer',
    'appliance',
    'mouse',
    'keyboard',
    'cable',
    'hdmi',
    'router',
    'wifi',
    'system',
    'device',
    'machine',
  ];

  static const List<String> facilitiesKeywords = [
    'door',
    'window',
    'wall',
    'ceiling',
    'roof',
    'elevator',
    'stairs',
    'desk',
    'chair',
    'table',
    'board',
    'whiteboard',
    'blackboard',
    'building',
    'hall',
    'hallway',
    'corridor',
    'room',
    'classroom',
    'floor',
    'tile',
    'ramp',
    'railing',
    'bench',
    'gym',
    'library',
    'canteen',
  ];

  // Feature 4: Smart Auto-Categorization matching Kotlin detectCategory function exactly
  static String detectCategory(String text) {
    final lower = text.toLowerCase();

    if (safetyKeywords.any((k) => lower.contains(k))) {
      return 'Safety';
    }
    if (maintenanceKeywords.any((k) => lower.contains(k))) {
      return 'Maintenance';
    }
    if (cleanlinessKeywords.any((k) => lower.contains(k))) {
      return 'Cleanliness';
    }
    if (equipmentKeywords.any((k) => lower.contains(k))) {
      return 'Equipment';
    }
    if (facilitiesKeywords.any((k) => lower.contains(k))) {
      return 'Facilities';
    }

    return '';
  }

  // SafeWalk Hazard Severity & Priority Engine
  static AIAnalysisResult analyzeIncident(String text) {
    if (text.trim().isEmpty) {
      return const AIAnalysisResult(
        suggestedCategory: 'Facilities',
        severity: 'Low',
        confidence: 0.0,
        reasoning: 'No description entered yet.',
        detectedKeywords: [],
      );
    }

    final lower = text.toLowerCase();
    final detectedCategory = detectCategory(text);
    final category = detectedCategory.isNotEmpty ? detectedCategory : 'Other';

    final matched = <String>[];
    for (final kw in [
      ...safetyKeywords,
      ...maintenanceKeywords,
      ...cleanlinessKeywords,
      ...equipmentKeywords,
      ...facilitiesKeywords,
    ]) {
      if (lower.contains(kw) && !matched.contains(kw)) {
        matched.add(kw);
      }
    }

    // Determine severity based on critical signals
    String severity = 'Low';
    if (lower.contains('fire') ||
        lower.contains('smoke') ||
        lower.contains('emergency') ||
        lower.contains('knife') ||
        lower.contains('threat') ||
        lower.contains('injury') ||
        lower.contains('exposed wire') ||
        lower.contains('collapse')) {
      severity = 'Emergency';
    } else if (lower.contains('hazard') ||
        lower.contains('danger') ||
        lower.contains('slippery') ||
        lower.contains('fight') ||
        lower.contains('electrical') ||
        lower.contains('spark') ||
        lower.contains('leak') ||
        lower.contains('shattered')) {
      severity = 'High';
    } else if (lower.contains('broken') ||
        lower.contains('damaged') ||
        lower.contains('clogged') ||
        lower.contains('flood') ||
        lower.contains('repair') ||
        lower.contains('stolen')) {
      severity = 'Medium';
    }

    final double confidence = matched.isNotEmpty
        ? (0.6 + (matched.length * 0.08)).clamp(0.65, 0.98)
        : 0.3;

    final reasoning = matched.isNotEmpty
        ? 'AI matched safety keywords: "${matched.take(3).join(', ')}" suggesting category "$category" with $severity priority.'
        : 'Classified based on general campus facility report patterns.';

    return AIAnalysisResult(
      suggestedCategory: category,
      severity: severity,
      confidence: confidence,
      reasoning: reasoning,
      detectedKeywords: matched,
    );
  }

  static const List<String> _nonsensePatterns = [
    'meme',
    'tiktok',
    'anime',
    'waifu',
    'wallpaper',
    'avatar',
    'profile_pic',
    'pfp',
    'funny',
    'joke',
    'prank',
    'shitpost',
    'cat',
    'dog',
    'pet',
    'food',
    'lunch',
    'dinner',
    'valorant',
    'genshin',
    'roblox',
    'minecraft',
    'dota',
    'mlbb',
    'asdf',
    'qwerty',
    'zxcv',
    '12345',
    'test123',
    'haha',
    'lol',
    'lmao',
    'nothing',
    'none',
    'idk',
    'random',
    'nonsense',
  ];

  /// Verifies that an attached photo shows a real campus problem under one of
  /// the 5 official categories.
  static Future<AIImageVerificationResult> verifyIncidentImage({
    required Uint8List imageBytes,
    required String fileName,
    required String reportTitle,
    required String reportDescription,
    required String selectedCategory,
  }) async {
    final geminiResult = await _verifyWithGeminiVision(
        imageBytes: imageBytes,
        fileName: fileName,
        reportTitle: reportTitle,
        reportDescription: reportDescription,
      selectedCategory: selectedCategory,
    );
    if (geminiResult != null) return geminiResult;

    final local = await _verifyWithOnDeviceVision(
      imageBytes: imageBytes,
      fileName: fileName,
      reportTitle: reportTitle,
      reportDescription: reportDescription,
      selectedCategory: selectedCategory,
    );

    // The offline check only looks at pixel colors, so it cannot tell whether
    // a real problem is shown.
    const note =
        'The AI check was unavailable, so a limited offline check was used. It cannot confirm that a problem is shown. Tap re-verify to try again.';
    return AIImageVerificationResult(
      isAcceptable: local.isAcceptable,
      needsMoreContext: local.needsMoreContext,
      confidence: local.confidence,
      detectedSubject: local.detectedSubject,
      suggestedCategory: local.suggestedCategory,
      feedback: '${local.feedback}\n\n$note',
      engineUsed: 'On-device check (limited)',
    );
  }

  /// Shrinks large phone photos (max 1280px side) and re-encodes them as PNG,
  /// so uploads are fast and HEIC/WebP files are sent in a format Gemini reads.
  static Future<Uint8List?> _prepareImageForVision(Uint8List bytes) async {
    try {
      final probe = await (await ui.instantiateImageCodec(bytes)).getNextFrame();
      final w = probe.image.width;
      final h = probe.image.height;
      const maxSide = 1280;
      ui.Image image = probe.image;
      if (w > maxSide || h > maxSide) {
        final scale = maxSide / (w > h ? w : h);
        final codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: (w * scale).round(),
          targetHeight: (h * scale).round(),
        );
        image = (await codec.getNextFrame()).image;
      }
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      return png?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  static String _guessMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heic';
    return 'image/jpeg';
  }

  static Future<AIImageVerificationResult?> _verifyWithGeminiVision({
    required Uint8List imageBytes,
    required String fileName,
    required String reportTitle,
    required String reportDescription,
    required String selectedCategory,
  }) async {
    try {
      final prepared = await _prepareImageForVision(imageBytes);
      final mimeType = prepared != null ? 'image/png' : _guessMimeType(fileName);
      final base64Image = base64Encode(prepared ?? imageBytes);

      final response = await FirebaseFunctions.instance
          .httpsCallable(
            'checkPhoto',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 45)),
          )
          .call({
            'image': base64Image,
            'mimeType': mimeType,
            'title': reportTitle.trim(),
            'category': selectedCategory.trim(),
            'description': reportDescription.trim(),
          });
      final data = response.data as Map;
      final usedModel = data['model']?.toString() ?? 'Gemini';
      final r = Map<String, dynamic>.from(data['result'] as Map);
      debugPrint('AI VISION: $r');

      final showsIssue = r['showsCampusIssue'] == true;
      final inappropriate = r['isInappropriate'] == true;
      final isAcceptable = showsIssue && !inappropriate;

      final suggestedCat = r['suggestedCategory']?.toString() ?? selectedCategory;
      final scene = r['sceneDescription']?.toString() ?? '';

      String feedback = r['feedback']?.toString().trim() ?? '';
      if (feedback.isEmpty) {
        if (inappropriate) {
          feedback = 'Rejected: This does not look like a real campus incident photo.';
        } else if (!showsIssue) {
          feedback =
              'Rejected: No campus problem is visible. Retake the photo so the problem is in the frame.';
        } else {
          feedback = 'Verified: A campus problem is visible.';
        }
      }

      return AIImageVerificationResult(
        isAcceptable: isAcceptable,
        confidence: 0.9,
        detectedSubject: scene.isNotEmpty ? scene : 'Campus photo',
        suggestedCategory: categories.contains(suggestedCat)
            ? suggestedCat
            : selectedCategory,
        feedback: feedback,
        engineUsed: 'Gemini Vision AI ($usedModel)',
      );
    } catch (e) {
      debugPrint('AI VISION unavailable: $e');
      return null;
    }
  }

  static Future<AIImageVerificationResult> _verifyWithOnDeviceVision({
    required Uint8List imageBytes,
    required String fileName,
    required String reportTitle,
    required String reportDescription,
    required String selectedCategory,
  }) async {
    final lowerFile = fileName.toLowerCase();
    final combinedText = '$reportTitle $reportDescription'.trim();
    final lowerText = combinedText.toLowerCase();

    // 0. Ensure selectedCategory is one of the 5 official categories
    if (!categories.contains(selectedCategory)) {
      return AIImageVerificationResult(
        isAcceptable: false,
        confidence: 0.96,
        detectedSubject: 'Invalid category "$selectedCategory"',
        suggestedCategory: 'Facilities',
        feedback:
            'Rejected: The report must be under one of the 5 official categories: Facilities, Maintenance, Safety, Cleanliness, or Equipment.',
        engineUsed: 'PUP-ALERT Vision AI',
      );
    }

    // 1. Check filename for obvious meme / game / anime media
    for (final bad in _nonsensePatterns) {
      if (lowerFile.contains(bad)) {
        return AIImageVerificationResult(
          isAcceptable: false,
          confidence: 0.94,
          detectedSubject: 'Unrelated media file ("$bad" detected)',
          suggestedCategory: selectedCategory,
          feedback:
              'Rejected: The uploaded file ("$fileName") appears to be a meme, game screenshot, or unrelated media rather than a real campus incident photo.',
          engineUsed: 'PUP-ALERT Vision AI',
        );
      }
    }

    // 2. Decode image and inspect pixel grid for lighting and detail
    int width = 0;
    int height = 0;
    double avgLuminance = 128.0;
    double darkRatio = 0.0;
    double brightRatio = 0.0;
    double colorStdDev = 40.0;
    double edgeStrength = 25.0;
    try {
      final codec = await ui.instantiateImageCodec(
        imageBytes,
        targetWidth: 64,
        targetHeight: 64,
      );
      final frame = await codec.getNextFrame();
      final image = frame.image;
      width = image.width;
      height = image.height;

      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );

      if (byteData != null) {
        final pixels = byteData.buffer.asUint8List();
        final totalPixels = (pixels.length ~/ 4).clamp(1, 100000);

        double sumLum = 0;
        double sumLumSq = 0;
        int darkCount = 0;
        int brightCount = 0;
        double edgeAccum = 0;
        int edgeSamples = 0;
        for (int i = 0; i < pixels.length; i += 4) {
          final r = pixels[i];
          final g = pixels[i + 1];
          final b = pixels[i + 2];

          final lum = 0.299 * r + 0.587 * g + 0.114 * b;
          sumLum += lum;
          sumLumSq += lum * lum;

          if (lum < 26) darkCount++;
          if (lum > 242) brightCount++;

          if (i >= 4) {
            final prevR = pixels[i - 4];
            final prevG = pixels[i - 3];
            final prevB = pixels[i - 2];
            final diff =
                ((r - prevR).abs() + (g - prevG).abs() + (b - prevB).abs()) /
                3.0;
            edgeAccum += diff;
            edgeSamples++;
          }
        }

        avgLuminance = sumLum / totalPixels;
        final variance =
            (sumLumSq / totalPixels) - (avgLuminance * avgLuminance);
        colorStdDev = variance > 0 ? _sqrt(variance) : 0.0;
        darkRatio = darkCount / totalPixels;
        brightRatio = brightCount / totalPixels;
        edgeStrength = edgeSamples > 0 ? (edgeAccum / edgeSamples) : 0.0;
      }
    } catch (_) {
      return AIImageVerificationResult(
        isAcceptable: false,
        confidence: 0.95,
        detectedSubject: 'Corrupted or unreadable image file',
        suggestedCategory: selectedCategory,
        feedback:
            'Rejected: The selected file could not be decoded as a valid photo. Please take or upload a clear JPEG/PNG photo of the incident.',
        engineUsed: 'PUP-ALERT Vision AI',
      );
    }

    // 3. Reject tiny icons/stickers
    if (width < 48 || height < 48 || imageBytes.lengthInBytes < 1200) {
      return AIImageVerificationResult(
        isAcceptable: false,
        confidence: 0.92,
        detectedSubject: 'Low-resolution icon / sticker',
        suggestedCategory: selectedCategory,
        feedback:
            'Rejected: Image resolution is too small or appears to be an icon/sticker. Please upload a real photo of the campus incident.',
        engineUsed: 'PUP-ALERT Vision AI',
      );
    }

    // 4. Reject pitch-black / covered camera lens photos
    if (avgLuminance < 18 || darkRatio > 0.86) {
      return AIImageVerificationResult(
        isAcceptable: false,
        confidence: 0.96,
        detectedSubject: 'Dark / covered camera frame',
        suggestedCategory: selectedCategory,
        feedback:
            'Rejected: The photo is almost completely black or the camera lens was covered. Please take a clear, well-lit photo showing the incident.',
        engineUsed: 'PUP-ALERT Vision AI',
      );
    }

    // 5. Reject completely blank / overexposed white frames
    if (avgLuminance > 244 || brightRatio > 0.88) {
      return AIImageVerificationResult(
        isAcceptable: false,
        confidence: 0.95,
        detectedSubject: 'Blank / overexposed white image',
        suggestedCategory: selectedCategory,
        feedback:
            'Rejected: The image appears blank or washed out. Please upload a clear photo showing the campus issue.',
        engineUsed: 'PUP-ALERT Vision AI',
      );
    }

    // 6. Reject solid-color / zero-detail / heavily blurred nonsense frames
    if (colorStdDev < 8.5 && edgeStrength < 3.0) {
      return AIImageVerificationResult(
        isAcceptable: false,
        confidence: 0.91,
        detectedSubject: 'Solid color / indistinct frame',
        suggestedCategory: selectedCategory,
        feedback:
            'Rejected: No recognizable facility, equipment, or hazard structure detected. Please upload a clear photo of what you are reporting.',
        engineUsed: 'PUP-ALERT Vision AI',
      );
    }

    // 7. Check Report Title, Description, and Category match (Facilities, Maintenance, Safety, Cleanliness, Equipment)
    if (reportTitle.trim().length < 3 && reportDescription.trim().length < 5) {
      return AIImageVerificationResult(
        isAcceptable: true,
        needsMoreContext: true,
        confidence: 0.80,
        detectedSubject:
            'Usable photo (awaiting Title & Description)',
        suggestedCategory: selectedCategory,
        feedback:
            'Photo received. Please fill in the Report Title and Description under "$selectedCategory" to complete verification.',
        engineUsed: 'PUP-ALERT Vision AI',
      );
    }

    if (_isGibberishOrNonsenseText(lowerText)) {
      return AIImageVerificationResult(
        isAcceptable: false,
        confidence: 0.94,
        detectedSubject: 'Nonsense report title or description',
        suggestedCategory: selectedCategory,
        feedback:
            'Rejected: Your report title/description contains nonsense or test text ("${reportTitle.trim()}"). Please describe a real campus issue under Facilities, Maintenance, Safety, Cleanliness, or Equipment.',
        engineUsed: 'PUP-ALERT Vision AI',
      );
    }

    final detectedCat = detectCategory(combinedText);
    if (detectedCat.isEmpty) {
      return AIImageVerificationResult(
        isAcceptable: false,
        confidence: 0.89,
        detectedSubject:
            'Report text does not match any of the 5 official categories',
        suggestedCategory: selectedCategory,
        feedback:
            'Rejected: Your report description must clearly describe a campus issue in one of the 5 categories: Facilities, Maintenance, Safety, Cleanliness, or Equipment.',
        engineUsed: 'PUP-ALERT Vision AI',
      );
    }

    if (detectedCat.toLowerCase() != selectedCategory.toLowerCase()) {
      return AIImageVerificationResult(
        isAcceptable: false,
        confidence: 0.91,
        detectedSubject:
            'Category mismatch (Described: $detectedCat vs Selected: $selectedCategory)',
        suggestedCategory: detectedCat,
        feedback:
            'Rejected: Your report describes a "$detectedCat" issue, but the selected category is "$selectedCategory". Please change the Category dropdown to "$detectedCat".',
        engineUsed: 'PUP-ALERT Vision AI',
      );
    }

    final textAnalysis = analyzeIncident(combinedText);

    return AIImageVerificationResult(
      isAcceptable: true,
      needsMoreContext: false,
      confidence: (0.86 + (textAnalysis.detectedKeywords.length * 0.03)).clamp(
        0.86,
        0.98,
      ),
      detectedSubject:
          'Photo of a $selectedCategory report',
      suggestedCategory: selectedCategory,
      feedback:
          'Photo accepted, and the report matches the "$selectedCategory" category (${textAnalysis.detectedKeywords.take(3).join(", ")}).',
      engineUsed: 'PUP-ALERT Vision AI',
    );
  }

  static bool _isGibberishOrNonsenseText(String lowerText) {
    final clean = lowerText.trim();
    if (clean.isEmpty) return false;

    for (final bad in _nonsensePatterns) {
      if (clean == bad ||
          clean.split(RegExp(r'\s+')).contains(bad)) {
        return true;
      }
    }

    // Check for repeated single characters like "aaaaaaa" or keyboard smashes with no vowels
    final lettersOnly = clean.replaceAll(RegExp(r'[^a-z]'), '');
    if (lettersOnly.length >= 5) {
      final uniqueChars = lettersOnly.split('').toSet().length;
      if (uniqueChars <= 2) return true;
      final vowelCount = RegExp(r'[aeiou]').allMatches(lettersOnly).length;
      if (vowelCount == 0) return true;
    }

    return false;
  }

  static double _sqrt(double x) {
    if (x <= 0) return 0;
    double guess = x / 2.0;
    for (int i = 0; i < 12; i++) {
      guess = 0.5 * (guess + x / guess);
    }
    return guess;
  }
}
