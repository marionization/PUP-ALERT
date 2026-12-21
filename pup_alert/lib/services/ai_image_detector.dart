import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

/// Asks the `checkAiImage` Cloud Function whether a photo looks AI-generated.
class AiImageDetector {
  /// 0 to 1, or null when the check could not run. Never blocks a report.
  static Future<double?> score(Uint8List bytes) async {
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable(
            'checkAiImage',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 20)),
          )
          .call({'image': base64Encode(bytes)});
      return ((result.data as Map)['score'] as num?)?.toDouble();
    } catch (e) {
      debugPrint('AI image check unavailable: $e');
      return null;
    }
  }
}
