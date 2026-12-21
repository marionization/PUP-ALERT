import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:pup_alert/services/ai_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A detailed grey scene with no people in it.
Future<Uint8List> scene() async {
  final random = Random(1);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  for (var x = 0; x < 64; x++) {
    for (var y = 0; y < 64; y++) {
      final v = 60 + random.nextInt(140);
      canvas.drawRect(
        ui.Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
        ui.Paint()..color = ui.Color.fromARGB(255, v, v, v),
      );
    }
  }
  final image = await recorder.endRecording().toImage(64, 64);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return png!.buffer.asUint8List();
}

void main() {
  testWidgets('a problem photo without a thumbs up is accepted', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final result = await tester.runAsync(
      () async => AIService.verifyIncidentImage(
        imageBytes: await scene(),
        fileName: 'photo.jpg',
        reportTitle: 'Broken pipe leak',
        reportDescription: 'Water leak from a broken pipe near the faucet',
        selectedCategory: 'Maintenance',
      ),
    );
    expect(result!.isAcceptable, isTrue, reason: result.feedback);
    expect(result.feedback.toLowerCase(), isNot(contains('thumb')));
  });
}
