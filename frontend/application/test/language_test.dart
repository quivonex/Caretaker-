import 'package:caretaker_mobile/app.dart';
import 'package:caretaker_mobile/l10n/app_language.dart';
import 'package:caretaker_mobile/storage/local_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    appLanguage.value = AppLanguage.english;
  });

  String marathi(String text) {
    appLanguage.value = AppLanguage.marathi;
    return tr(text);
  }

  test('English is shown as written', () {
    expect(tr('Save'), 'Save');
  });

  test('fixed texts, in any case and with an ending', () {
    expect(marathi('Save'), 'सेव्ह करा');
    expect(marathi('SAVE'), 'सेव्ह करा');
    expect(marathi('UPI ID (optional)'), 'UPI ID (ऐच्छिक)');
  });

  test('numbers, dates and statuses inside a text', () {
    expect(marathi('5 notifications in total'), 'एकूण 5 सूचना');
    expect(marathi('26 Dec 2026 at 09:00 - 3 day(s)'),
        '26 डिसें 2026, 09:00 वाजता - 3 दिवस');
    expect(marathi('Status: On the way'), 'स्थिती: वाटेत आहे');
  });

  test('names and notes stay as typed', () {
    for (final text in ['Ravi Kumar', 'Flat 3, New Road', 'a@b.com',
        'Blood pressure, sugar']) {
      expect(marathi(text), text);
    }
  });

  test('trArgs and trValidator', () {
    appLanguage.value = AppLanguage.hindi;
    expect(trArgs('for {0}', ['Asha']), 'Asha के लिए');
    final validator = trValidator<String>((_) => 'This field is required.');
    expect(validator!(''), 'यह ज़रूरी है।');
    expect(trValidator<String>(null), isNull);
  });

  test('the choice is kept for the next start', () async {
    await LanguageController(LocalStorage()).select(AppLanguage.hindi);
    final next = LanguageController(LocalStorage());
    await next.restore();
    expect(next.value, AppLanguage.hindi);
  });

  testWidgets('picking a language changes the open screen and keeps the form',
      (tester) async {
    // Some animations never end, so pumpAndSettle cannot be used.
    Future<void> wait() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    await tester.pumpWidget(const CaretakerApp());
    await wait();
    expect(find.text('Welcome Back!'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'a@b.com');

    await tester.tap(find.byIcon(Icons.translate_rounded));
    await wait();
    await tester.tap(find.text('मराठी'));
    await wait();

    expect(find.text('Welcome Back!'), findsNothing);
    expect(find.text('पुन्हा स्वागत आहे!'), findsOneWidget);
    expect(find.text('a@b.com'), findsOneWidget);
  });
}
