import 'package:cloud_firestore/cloud_firestore.dart';

/// Marca una invitación como "asistio" e incrementa totalAsistentes del
/// evento de forma atómica. Si ya estaba en "asistio", no hace nada
/// (evita doble conteo). Separado de la UI para poder testearlo sin device.
Future<void> registrarAsistenciaTx(
  FirebaseFirestore db,
  String invitationId,
  String eventId,
) async {
  final invRef = db.collection("invitations").doc(invitationId);
  final eventRef = db.collection("events").doc(eventId);

  await db.runTransaction((tx) async {
    final invSnap = await tx.get(invRef);

    if (invSnap.data()?["status"] == "asistio") {
      return;
    }

    tx.update(invRef, {"status": "asistio"});
    tx.update(eventRef, {
      "totalAsistentes": FieldValue.increment(1),
    });
  });
}
