import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingerprint/services/asistencia.dart';

void main() {
  group('registrarAsistenciaTx', () {
    test('marca asistio e incrementa totalAsistentes', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('events').doc('e1').set({'totalAsistentes': 0});
      await db
          .collection('invitations')
          .doc('i1')
          .set({'status': 'aceptado', 'eventId': 'e1'});

      await registrarAsistenciaTx(db, 'i1', 'e1');

      final ev = await db.collection('events').doc('e1').get();
      final inv = await db.collection('invitations').doc('i1').get();

      expect(ev.data()!['totalAsistentes'], 1);
      expect(inv.data()!['status'], 'asistio');
    });

    test('no cuenta dos veces si ya asistió', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('events').doc('e1').set({'totalAsistentes': 0});
      await db
          .collection('invitations')
          .doc('i1')
          .set({'status': 'aceptado', 'eventId': 'e1'});

      await registrarAsistenciaTx(db, 'i1', 'e1');
      await registrarAsistenciaTx(db, 'i1', 'e1');

      final ev = await db.collection('events').doc('e1').get();
      expect(ev.data()!['totalAsistentes'], 1);
    });
  });
}
