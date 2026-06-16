import 'package:fingerprint/screens/create_event_screen.dart';
import 'package:fingerprint/screens/invite_contacts_screen.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:local_auth/local_auth.dart';
import 'package:fingerprint/screens/add_contact_screen.dart';
import 'package:fingerprint/utils/estado.dart';
import 'package:fingerprint/services/asistencia.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {

late TabController _tabController;
final uid = FirebaseAuth.instance.currentUser!.uid;

/// Elimina un contacto en ambos sentidos (yo y el otro usuario).
Future<void> eliminarContacto(String contactoUid) async {
  final db = FirebaseFirestore.instance;
  final batch = db.batch();

  batch.delete(
    db.collection("users").doc(uid).collection("contacts").doc(contactoUid),
  );
  batch.delete(
    db.collection("users").doc(contactoUid).collection("contacts").doc(uid),
  );

  await batch.commit();
}

/// Registra la asistencia de un invitado que ya aceptó.
/// Si el evento exige control biométrico, pide huella/FaceID primero.
/// Usa una transacción para marcar la invitación e incrementar
/// totalAsistentes sin doble conteo.
Future<void> registrarAsistencia(
  BuildContext sheetContext,
  String invitationId,
  Map<String, dynamic> invitacionData,
  bool requiereBiometrico,
) async {
  if (requiereBiometrico) {
    final localAuth = LocalAuthentication();
    bool autenticado = false;

    try {
      final disponible = await localAuth.isDeviceSupported() &&
          await localAuth.canCheckBiometrics;

      if (!disponible) {
        if (!sheetContext.mounted) return;
        ScaffoldMessenger.of(sheetContext).showSnackBar(
          const SnackBar(
            content: Text(
              "Este dispositivo no tiene biometría configurada",
            ),
          ),
        );
        return;
      }

      autenticado = await localAuth.authenticate(
        localizedReason:
            "Confirma tu identidad para registrar tu asistencia",
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      autenticado = false;
    }

    if (!autenticado) {
      if (!sheetContext.mounted) return;
      ScaffoldMessenger.of(sheetContext).showSnackBar(
        const SnackBar(
          content: Text("Autenticación biométrica fallida"),
        ),
      );
      return;
    }
  }

  try {
    await registrarAsistenciaTx(
      FirebaseFirestore.instance,
      invitationId,
      invitacionData["eventId"],
    );
  } catch (_) {
    if (!sheetContext.mounted) return;
    ScaffoldMessenger.of(sheetContext).showSnackBar(
      const SnackBar(
        content: Text("No se pudo registrar la asistencia"),
      ),
    );
    return;
  }

  if (!sheetContext.mounted) return;
  Navigator.pop(sheetContext);

  if (!mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text("Asistencia registrada")),
  );
}

void mostrarDetalleInvitacion(
  BuildContext context,
  String invitationId,
  Map<String, dynamic> invitacionData,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      return FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection("events")
            .doc(invitacionData["eventId"])
            .get(),
        builder: (context, eventSnap) {

          if (!eventSnap.hasData) {
            return const SizedBox(
              height: 300,
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final eventData =
              eventSnap.data!.data() as Map<String, dynamic>?;

          if (eventData == null) {
            return const SizedBox(
              height: 300,
              child: Center(child: Text("Evento no disponible")),
            );
          }

          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance
                .collection("users")
                .doc(eventData["createdBy"])
                .get(),
            builder: (context, userSnap) {

              if (!userSnap.hasData) {
                return const SizedBox(
                  height: 300,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final userData =
                  userSnap.data!.data() as Map<String, dynamic>?;

              final nombreCompleto = userData == null
                  ? "Desconocido"
                  : "${userData["nombres"] ?? ""} ${userData["apellidos"] ?? ""}";

              return SizedBox(
                height: MediaQuery.of(context).size.height * 0.85,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 30,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        // 🔵 TITULO
                        Text(
                          eventData["titulo"] ?? "Sin título",
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 15),

                        Text(
                          "Descripción: ${eventData["descripcion"] ?? "-"}",
                        ),

                        const SizedBox(height: 10),

                        Text("Lugar: ${eventData["lugar"] ?? "-"}"),

                        const SizedBox(height: 10),

                        Text("Hora inicio: ${eventData["horaInicio"] ?? "-"}"),
                        Text("Hora fin: ${eventData["horaFin"] ?? "-"}"),

                        const SizedBox(height: 10),

                        Text(
                          "Fecha: ${eventData["fechaEvento"] != null
                              ? (eventData["fechaEvento"] as Timestamp)
                                  .toDate()
                                  .toString()
                              : "-"}",
                        ),

                        const SizedBox(height: 20),

                        // 👤 CREADO POR (CORREGIDO)
                        Text(
                          "Creado por: $nombreCompleto",
                          style: const TextStyle(
                            fontWeight: FontWeight.w500,
                          ),
                        ),

                        const SizedBox(height: 25),

                        // 🔘 ACEPTAR / RECHAZAR (solo si pendiente)
                        if (invitacionData["status"] == "pendiente")
                          Row(
                            children: [

                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
                                    await FirebaseFirestore.instance
                                        .collection("invitations")
                                        .doc(invitationId)
                                        .update({
                                      "status": "aceptado",
                                    });

                                    if (!context.mounted) return;
                                    Navigator.pop(context);
                                  },
                                  child: const Text("Aceptar"),
                                ),
                              ),

                              const SizedBox(width: 10),

                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                  ),
                                  onPressed: () async {
                                    await FirebaseFirestore.instance
                                        .collection("invitations")
                                        .doc(invitationId)
                                        .update({
                                      "status": "rechazado",
                                    });

                                    if (!context.mounted) return;
                                    Navigator.pop(context);
                                  },
                                  child: const Text("Rechazar"),
                                ),
                              ),
                            ],
                          ),

                        // ✅ REGISTRAR ASISTENCIA (solo si ya aceptó)
                        if (invitacionData["status"] == "aceptado")
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              icon: Icon(
                                eventData["controlBiometrico"] == true
                                    ? Icons.fingerprint
                                    : Icons.how_to_reg,
                              ),
                              label: Text(
                                eventData["controlBiometrico"] == true
                                    ? "Registrar asistencia (huella)"
                                    : "Registrar asistencia",
                              ),
                              onPressed: () => registrarAsistencia(
                                context,
                                invitationId,
                                invitacionData,
                                eventData["controlBiometrico"] == true,
                              ),
                            ),
                          ),

                        // ✔️ YA ASISTIÓ
                        if (invitacionData["status"] == "asistio")
                          Row(
                            children: const [
                              Icon(Icons.how_to_reg, color: Colors.blue),
                              SizedBox(width: 8),
                              Text(
                                "Asistencia registrada",
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    },
  );
}
Stream<DocumentSnapshot<Map<String, dynamic>>>
    get userStream {

  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .snapshots();
}

Widget _buildFAB() {
  
  switch (_tabController.index) {

    // Invitaciones
    case 0:
      return const SizedBox();
    // Eventos creados
    case 1:
      return FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CreateEventScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text("Crear Evento"),
      );

    // Contactos
    case 2:
      return FloatingActionButton.extended(
        onPressed: () {

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>  const AddContactScreen(),
            ),
          );

        },
        icon: const Icon(Icons.person_add),
        label: const Text("Añadir Contacto"),
      );

    default:
      return const SizedBox();
  }
}
  
  @override
  void initState() {
    super.initState();

    _tabController = TabController(
      length: 3,
      vsync: this,
    );
    
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      floatingActionButton:  AnimatedBuilder(
  animation: _tabController,
  builder: (context, _) {
    return _buildFAB();
  },
),

      body: SafeArea(
        child: Column(
          children: [

            Container(
              padding: const EdgeInsets.all(20),

              child:StreamBuilder<
    DocumentSnapshot<
        Map<String, dynamic>>>(
  stream: userStream,

  builder: (context, snapshot) {

    if (!snapshot.hasData) {

      return const Center(
        child:
            CircularProgressIndicator(),
      );
    }

    final data = snapshot.data!.data();

    if (data == null) {
      return const SizedBox();
    }

    return Row(
      children: [

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              Text(
                "Hola, ${data["nombres"]} 👋",
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                data["email"] ?? "",
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),

        CircleAvatar(
          radius: 28,
          backgroundColor:
              Colors.blue.shade100,
          child: const Icon(
            Icons.person,
            size: 32,
          ),
        ),

        IconButton(
          tooltip: "Cerrar sesión",
          icon: const Icon(Icons.logout),
          onPressed: () {
            FirebaseAuth.instance.signOut();
            // AuthGate detecta el cierre de sesión y vuelve a Login.
          },
        ),
      ],
    );
  },
),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(15),
                ),

                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,

                  dividerColor: Colors.transparent,

                  tabs: const [
                    Tab(
                      text: "Invitaciones",
                    ),
                    Tab(
                      text: "Eventos Creados",
                    ),
                    Tab(
                      text: "Contactos",
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [

                  /// INVITACIONES

                  StreamBuilder<QuerySnapshot>(

                  stream: FirebaseFirestore.instance
                      .collection("invitations")
                      .where(
                        "toUserId",
                        isEqualTo: uid,
                      ) 
                      .snapshots(),

                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text("Error: ${snapshot.error}"),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: Text("Sin datos"));
                    }

                    final invitaciones = snapshot.data!.docs;

                    if (invitaciones.isEmpty) {
                      return const Center(child: Text("No tienes invitaciones"));
                    }
                    return ListView.builder(

                      padding:
                          const EdgeInsets.all(15),

                      itemCount:
                          invitaciones.length,

                      itemBuilder:
                          (context, index) {

                        final invitacion =
                            invitaciones[index];

                        final data =
                            invitacion.data()
                                as Map<String, dynamic>;

                        return Card(

                          margin:
                              const EdgeInsets.only(
                            bottom: 15,
                          ),

                          child: ListTile(
                            onTap: () {
  mostrarDetalleInvitacion(context, invitacion.id, data);
},
                            leading: Icon(
                              estadoIcon(
                                data["status"],
                              ),
                              color: estadoColor(
                                data["status"],
                              ),
                              size: 35,
                            ),

                            title: Text(
                              data["eventTitle"] ??
                                  "",
                              style:
                                  const TextStyle(
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),

                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                const SizedBox(height: 8),

                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: estadoColor(data["status"]).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    data["status"],
                                    style: TextStyle(
                                      color: estadoColor(data["status"]),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                                                        
                          ),
                        );
                      },
                    );
                  },
                ),
                  /// EVENTOS CREADOS
                  ///  
                  StreamBuilder<QuerySnapshot>(

  stream: FirebaseFirestore.instance
      .collection('events')
      .where(
        'createdBy',
        isEqualTo: uid,
      )
      .snapshots(),

  builder: (context, snapshot) {

    if (!snapshot.hasData) {
      return const Center(
        child:
            CircularProgressIndicator(),
      );
    }

    final eventos =
        snapshot.data!.docs;

    if (eventos.isEmpty) {
      return const Center(
        child: Text(
          "No tienes eventos",
        ),
      );
    }

    return ListView.builder(

      padding:
          const EdgeInsets.all(15),

      itemCount: eventos.length,

      itemBuilder:
          (context, index) {

        final evento =
            eventos[index];

        final data =
            evento.data()
                as Map<String, dynamic>;

        return Card(

          margin:
              const EdgeInsets.only(
            bottom: 15,
          ),

          child: Padding(

            padding:
                const EdgeInsets.all(
              15,
            ),

            child: Column(

              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,

              children: [
                Row(

                  crossAxisAlignment:
                      CrossAxisAlignment.center,

                  children: [

                    Expanded(

                      child: Text(

                        data["titulo"] ?? "",

                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                    ),

                    ElevatedButton.icon(

                      onPressed: () {

                        Navigator.push(

                          context,

                          MaterialPageRoute(

                            builder: (_) =>
                                InviteContactsScreen(
                              eventId: evento.id,
                            ),
                          ),
                        );
                      },

                      icon: const Icon(
                        Icons.person_add,
                        size: 18,
                      ),

                      label: const Text(
                        "Invitar",
                      ),
                    ),
                  ],
                ),
                const SizedBox(
                    height: 10),

                Text(
                  "📍 ${data["lugar"] ?? ""}",
                ),

                Text(
                  "👥 Invitados: ${data["totalInvitados"] ?? 0}",
                ),

                Text(
                  "✅ Asistentes: ${data["totalAsistentes"] ?? 0}",
                ),
 
              ],
            ),
          ),
        );
      },
    );
  },
),
                  
                  // contactos //////
                  StreamBuilder<QuerySnapshot>(

                    stream: FirebaseFirestore.instance
                        .collection("users")
                        .doc(uid)
                        .collection("contacts")
                        .orderBy("addedAt",
                            descending: true)
                        .snapshots(),

                    builder: (context, snapshot) {

                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {

                        return const Center(
                          child:
                              CircularProgressIndicator(),
                        );
                      }

                      if (!snapshot.hasData ||
                          snapshot.data!.docs.isEmpty) {

                        return const Center(
                          child: Text(
                            "No tienes contactos",
                          ),
                        );
                      }

                      final contactos =
                          snapshot.data!.docs;

                      return ListView.builder(

                        padding:
                            const EdgeInsets.all(15),

                        itemCount:
                            contactos.length,

                        itemBuilder: (context, index) {

                          final contacto = contactos[index];
                          final data = contacto.data() as Map<String, dynamic>;
                          return FutureBuilder<DocumentSnapshot>(

                            future: FirebaseFirestore.instance
                                .collection("users")
                                .doc(data["userId"])
                                .get(),

                            builder: (context, userSnapshot) {

                              if (!userSnapshot.hasData) {

                                return const Card(
                                  child: ListTile(
                                    title: Text(
                                      "Cargando...",
                                    ),
                                  ),
                                );
                              }

                              final userData =
                                  userSnapshot.data!.data()
                                      as Map<String, dynamic>;

                              return Card(

                                margin:
                                    const EdgeInsets.only(
                                  bottom: 15,
                                ),

                                child: ListTile(

                                  leading:
                                      const CircleAvatar(
                                    child: Icon(Icons.person),
                                  ),

                                  title: Text(
                                    "${userData["nombres"]} ${userData["apellidos"]}",
                                  ),

                                  subtitle: Text(
                                    userData["email"],
                                  ),

                                  trailing: IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                    ),
                                    onPressed: () async {
                                      final confirmar =
                                          await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text(
                                            "Eliminar contacto",
                                          ),
                                          content: const Text(
                                            "¿Eliminar este contacto?",
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const Text("Cancelar"),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, true),
                                              child: const Text("Eliminar"),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (confirmar == true) {
                                        await eliminarContacto(
                                          data["userId"],
                                        );
                                      }
                                    },
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

