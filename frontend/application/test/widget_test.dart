import 'package:caretaker_mobile/providers/session_provider.dart';
import 'package:caretaker_mobile/screens/auth/login_screen.dart';
import 'package:caretaker_mobile/services/app_services.dart';
import 'package:caretaker_mobile/widgets/common/app_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Opens sign-in page', (WidgetTester tester) async {
    final services = AppServices.create();
    final session = SessionController(services, const {});

    await tester.pumpWidget(
      AppScope(
        services: services,
        session: session,
        child: const MaterialApp(
          home: LoginScreen(allowRegistration: true),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
