import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingerprint/screens/add_contact_screen.dart';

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
  testWidgets('agregar contacto: búsqueda case-insensitive y bidireccional',
      (tester) async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'me_uid', email: 'me@mail.com'),
    );

    // Usuario destino ya registrado (email en minúsculas).
    await firestore.collection('users').doc('contact_uid').set({
      'uid': 'contact_uid',
      'nombres': 'Ana',
      'apellidos': 'Lopez',
      'email': 'ana@mail.com',
    });

    await pumpRoute(
      tester,
      AddContactScreen(auth: auth, firestore: firestore),
    );

    // Busca con mayúsculas: debe encontrarlo igual.
    await tester.enterText(find.byType(TextField), 'ANA@Mail.com');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Buscar'));
    await tester.pumpAndSettle();

    expect(find.text('Ana Lopez'), findsOneWidget);

    await tester.tap(find.text('Agregar Contacto'));
    await tester.pumpAndSettle();

    // Contacto guardado en ambas direcciones.
    final mio = await firestore
        .collection('users')
        .doc('me_uid')
        .collection('contacts')
        .doc('contact_uid')
        .get();
    final suyo = await firestore
        .collection('users')
        .doc('contact_uid')
        .collection('contacts')
        .doc('me_uid')
        .get();

    expect(mio.exists, true);
    expect(suyo.exists, true);
  });

  testWidgets('muestra mensaje si el usuario no existe', (tester) async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'me_uid'),
    );

    await pumpRoute(
      tester,
      AddContactScreen(auth: auth, firestore: firestore),
    );

    await tester.enterText(find.byType(TextField), 'nadie@mail.com');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Buscar'));
    await tester.pumpAndSettle();

    expect(
      find.text('No se encontró ningún usuario con ese correo'),
      findsOneWidget,
    );
  });
}
