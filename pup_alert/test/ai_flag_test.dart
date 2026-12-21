import 'package:flutter_test/flutter_test.dart';
import 'package:pup_alert/models/report_model.dart';

void main() {
  test('aiScore survives Firestore and flags at 0.5', () {
    final r = Report.fromFirestore(Report(aiScore: 0.5).toFirestore(), 'a');
    expect(r.aiScore, 0.5);
    expect(r.aiFlagged, isTrue);
    expect(r.copyWith(status: 'Resolved').aiScore, 0.5);
  });

  test('low or missing score is not flagged', () {
    expect(Report(aiScore: 0.49).aiFlagged, isFalse);
    expect(Report.fromFirestore({}, 'b').aiScore, isNull);
    expect(Report.fromFirestore({}, 'b').aiFlagged, isFalse);
  });
}
