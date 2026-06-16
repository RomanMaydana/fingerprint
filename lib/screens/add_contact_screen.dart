import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddContactScreen extends StatefulWidget {
  /// Inyectables para test; en producción se usan las instancias reales.
  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;

  const AddContactScreen({
    super.key,
    this.auth,
    this.firestore,
  });

  @override
  State<AddContactScreen> createState() =>
      _AddContactScreenState();
}

class _AddContactScreenState extends State<AddContactScreen> {
  final _emailController = TextEditingController();
  Map<String, dynamic>? usuarioEncontrado;
  bool buscando = false;
  bool noEncontrado = false;

  FirebaseAuth get _auth => widget.auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _db =>
      widget.firestore ?? FirebaseFirestore.instance;

  Future<void> buscarUsuario() async {

  final correo =
      _emailController.text.trim().toLowerCase();

  if (correo.isEmpty) {
    return;
  }

  setState(() {
    buscando = true;
    usuarioEncontrado = null;
    noEncontrado = false;
  });

  final resultado = await _db
          .collection("users")
          .where(
            "email",
            isEqualTo: correo,
          )
          .get();

  if (!mounted) return;

  setState(() {
    buscando = false;
    if (resultado.docs.isNotEmpty) {
      usuarioEncontrado = resultado.docs.first.data();
      noEncontrado = false;
    } else {
      usuarioEncontrado = null;
      noEncontrado = true;
    }
  });
}

  Future<void> agregarContacto() async {

  if (usuarioEncontrado == null) {

    return;
  }
  
  final uidActual =
      _auth.currentUser!.uid;

  final uidContacto =
      usuarioEncontrado!["uid"];

  if (uidActual == uidContacto) {

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content: Text(
          "No puedes agregarte a ti mismo",
        ),
      ),
    );

    return;
  }

  // Contacto bidireccional: ambos quedan en la lista del otro.
  final db = _db;
  final batch = db.batch();

  batch.set(
    db
        .collection("users")
        .doc(uidActual)
        .collection("contacts")
        .doc(uidContacto),
    {
      "userId": uidContacto,
      "addedAt": FieldValue.serverTimestamp(),
    },
  );

  batch.set(
    db
        .collection("users")
        .doc(uidContacto)
        .collection("contacts")
        .doc(uidActual),
    {
      "userId": uidActual,
      "addedAt": FieldValue.serverTimestamp(),
    },
  );

  await batch.commit();

  if (mounted) {

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content:
            Text("Contacto agregado"),
      ),
    );

    Navigator.pop(context);
  }
}

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: const Text(
          "Añadir Contacto",
        ),
      ),

      body: Padding(

  padding: const EdgeInsets.all(20),

  child: Column(

    children: [

      TextField(

        controller:
            _emailController,

        decoration:
            const InputDecoration(

          labelText:
              "Correo electrónico",

          border:
              OutlineInputBorder(),
        ),
      ),

      const SizedBox(height: 20),

      ElevatedButton(

        onPressed: buscarUsuario,

        child: const Text(
          "Buscar",
        ),
      ),

      const SizedBox(height: 30),

      if (buscando)

        const CircularProgressIndicator(),

      if (noEncontrado)

        const Text(
          "No se encontró ningún usuario con ese correo",
          style: TextStyle(color: Colors.red),
        ),

      if (usuarioEncontrado != null) ...[

  Card(
    child: ListTile(
      leading: const CircleAvatar(
        child: Icon(Icons.person),
      ),

      title: Text(
        "${usuarioEncontrado!["nombres"]} ${usuarioEncontrado!["apellidos"]}",
      ),

      subtitle: Text(
        usuarioEncontrado!["email"],
      ),
    ),
  ),

  const SizedBox(height: 20),

  ElevatedButton.icon(
    onPressed: agregarContacto,
    icon: const Icon(Icons.person_add),
    label: const Text(
      "Agregar Contacto",
    ),
  ),
],
    ],
  ),
),
    );
  }
}