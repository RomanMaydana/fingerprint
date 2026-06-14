import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddContactScreen extends StatefulWidget {
  const AddContactScreen({super.key});

  @override
  State<AddContactScreen> createState() =>
      _AddContactScreenState();
}

class _AddContactScreenState extends State<AddContactScreen> {
  final _emailController = TextEditingController();
  Map<String, dynamic>? usuarioEncontrado;
  bool buscando = false;

  Future<void> buscarUsuario() async {

  final correo =
      _emailController.text.trim();

  if (correo.isEmpty) {
    return;
  }

  setState(() {
    buscando = true;
    usuarioEncontrado = null;
  });

  final resultado = await FirebaseFirestore.instance
          .collection("users")
          .where(
            "email",
            isEqualTo: correo,
          )
          .get();

  if (resultado.docs.isNotEmpty) {

    setState(() {

      usuarioEncontrado =
          resultado.docs.first.data();

    });

  }

  setState(() {
    buscando = false;
  });
}

  Future<void> agregarContacto() async {

  if (usuarioEncontrado == null) {

    return;
  }
  
  final uidActual =
      FirebaseAuth.instance.currentUser!.uid;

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

  await FirebaseFirestore.instance
      .collection("users")
      .doc(uidActual)
      .collection("contacts")
      .doc(uidContacto)
      .set({

    "userId": uidContacto,

    "addedAt":
        FieldValue.serverTimestamp(),
  });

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