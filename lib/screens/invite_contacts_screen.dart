import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class InviteContactsScreen extends StatefulWidget {

  final String eventId;

  const InviteContactsScreen({
    super.key,
    required this.eventId,
  });

  @override
  State<InviteContactsScreen> createState() => _InviteContactsScreenState();
}

class _InviteContactsScreenState extends State<InviteContactsScreen> {
final Set<String> contactosSeleccionados = {};
final uidActual = FirebaseAuth.instance.currentUser!.uid;
Future<void> enviarInvitaciones() async {

  if (contactosSeleccionados.isEmpty) {

    ScaffoldMessenger.of(context)
        .showSnackBar(

      const SnackBar(
        content: Text(
          "Seleccione al menos un contacto",
        ),
      ),
    );

    return;
  }

  // Obtener información del evento

  final eventoDoc =
      await FirebaseFirestore.instance
          .collection("events")
          .doc(widget.eventId)
          .get();

  final eventoData =
      eventoDoc.data();

  if (eventoData == null) {
    return;
  }

  final tituloEvento =
      eventoData["titulo"];
for (final uidInvitado
    in contactosSeleccionados) {

  final existente =
      await FirebaseFirestore.instance
          .collection("invitations")
          .where(
            "eventId",
            isEqualTo:
                widget.eventId,
          )
          .where(
            "toUserId",
            isEqualTo:
                uidInvitado,
          )
          .limit(1)
          .get();

  if (existente.docs.isNotEmpty) {

    continue;
  }

  await FirebaseFirestore.instance
      .collection("invitations")
      .add({

    "eventId":
        widget.eventId,

    "eventTitle":
        tituloEvento,

    "fromUserId":
        uidActual,

    "toUserId":
        uidInvitado,

    "status":
        "pendiente",

    "createdAt":
        FieldValue.serverTimestamp(),
  });
}
  await FirebaseFirestore.instance
      .collection("events")
      .doc(widget.eventId)
      .update({
"totalInvitados":
    await FirebaseFirestore
        .instance
        .collection(
          "invitations",
        )
        .where(
          "eventId",
          isEqualTo:
              widget.eventId,
        )
        .get()
        .then(
          (value) =>
              value.docs.length,
        ),
  });

  if (!mounted) return;

  ScaffoldMessenger.of(context)
      .showSnackBar(

    const SnackBar(
      content: Text(
        "Invitaciones enviadas",
      ),
    ),
  );

  Navigator.pop(context);
}
  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: const Text(
          "Invitar Contactos",
        ),
      ),

      body: Padding(

        padding: const EdgeInsets.all(20),

        child: Column(

          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [

            const Icon(
              Icons.people,
              size: 100,
              color: Colors.blue,
            ),

            const SizedBox(height: 20),

            FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection("events")
                  .doc(widget.eventId)
                  .get(),
              builder: (context, snapshot) {
                final data =
                    snapshot.data?.data() as Map<String, dynamic>?;
                final titulo = data?["titulo"] ?? "Evento";
                return Text(
                  titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),

            const SizedBox(height: 5),

            const Text(
              "Selecciona los contactos a invitar",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 30),

Expanded(

  child: StreamBuilder<QuerySnapshot>(

    stream: FirebaseFirestore.instance
        .collection("users")
        .doc(uidActual)
        .collection("contacts")
        .orderBy(
          "addedAt",
          descending: true,
        )
        .snapshots(),

    builder: (context, snapshot) {

      if (!snapshot.hasData) {

        return const Center(
          child:
              CircularProgressIndicator(),
        );
      }

      final contactos =
          snapshot.data!.docs;

      if (contactos.isEmpty) {

        return const Center(
          child: Text(
            "No tienes contactos",
          ),
        );
      }

      return ListView.builder(

        itemCount:
            contactos.length,

        itemBuilder:
            (context, index) {

          final contacto =
              contactos[index];

          final data =
              contacto.data()
                  as Map<String, dynamic>;

          return FutureBuilder<DocumentSnapshot>(

            future:
                FirebaseFirestore.instance
                    .collection("users")
                    .doc(
                      data["userId"],
                    )
                    .get(),

            builder: (context,
                userSnapshot) {

              if (!userSnapshot
                  .hasData) {

                return const SizedBox();
              }

              final userData =
                  userSnapshot.data!
                          .data()
                      as Map<String,
                          dynamic>;

              final contactoUid =
                  data["userId"];

              return Card(

                child: CheckboxListTile(

                  value:
                      contactosSeleccionados
                          .contains(
                    contactoUid,
                  ),

                  onChanged:
                      (value) {

                    setState(() {

                      if (value ==
                          true) {

                        contactosSeleccionados
                            .add(
                          contactoUid,
                        );

                      } else {

                        contactosSeleccionados
                            .remove(
                          contactoUid,
                        );
                      }
                    });
                  },

                  secondary:
                      const CircleAvatar(
                    child: Icon(
                      Icons.person,
                    ),
                  ),

                  title: Text(
                    "${userData["nombres"]} ${userData["apellidos"]}",
                  ),

                  subtitle: Text(
                    userData["email"],
                  ),
                ),
              );
            },
          );
        },
      );
    },
  ),
),
            
            const Spacer(),

            SizedBox(

              height: 55,

              child: ElevatedButton.icon(

                onPressed:enviarInvitaciones,

                icon: const Icon(
                  Icons.send,
                ),

                label: const Text(
                  "Enviar Invitaciones",
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}