import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingerprint/main.dart';
import 'package:fingerprint/screens/login_screen.dart';

void main() {
  testWidgets('AuthGate muestra Login cuando no hay sesión', (tester) async {
    final auth = MockFirebaseAuth(signedIn: false);

    await tester.pumpWidget(
      MaterialApp(home: AuthGate(auth: auth)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
