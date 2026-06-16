import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingerprint/screens/register_screen.dart';

/// Empuja [child] sobre una página base, así un Navigator.pop posterior
/// no deja el navigator vacío (que dispararía un assert en test).
Future<void> pumpRoute(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => child),
            ),
            child: const Text('__open__'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('__open__'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('registro guarda el email en minúsculas', (tester) async {
    final auth = MockFirebaseAuth();
    final firestore = FakeFirebaseFirestore();

    await pumpRoute(
      tester,
      RegisterScreen(auth: auth, firestore: firestore),
    );

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Juan'); // nombres
    await tester.enterText(campos.at(1), 'Perez'); // apellidos
    await tester.enterText(campos.at(2), 'Test@MAIL.com'); // email
    await tester.enterText(campos.at(3), '123456'); // contraseña
    await tester.enterText(campos.at(4), '123456'); // confirmar

    final boton = find.widgetWithText(ElevatedButton, 'Crear Cuenta');
    await tester.ensureVisible(boton);
    await tester.pumpAndSettle();
    await tester.tap(boton);
    await tester.pumpAndSettle();

    final users = await firestore.collection('users').get();
    expect(users.docs.length, 1);
    expect(users.docs.first.data()['email'], 'test@mail.com');
    expect(users.docs.first.data()['nombres'], 'Juan');
  });
}
