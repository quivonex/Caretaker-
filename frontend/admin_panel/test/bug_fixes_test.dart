import 'package:caretaker_admin_panel/services/push_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BUG-043: Firebase initialization & push service', () {
    setUp(() {
      PushService.resetForTesting();
    });

    test('initFirebase with short timeout handles failure gracefully', () async {
      // Without full firebase core initialized in mock test, initFirebase times out / catches error safely
      final ready = await PushService.initFirebase(
          timeout: const Duration(milliseconds: 100));
      expect(ready, isFalse);
    });
  });
}
