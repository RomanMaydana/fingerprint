import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() =>
      _CreateEventScreenState();
}

class _CreateEventScreenState
    extends State<CreateEventScreen> {

  final _nombreController =
      TextEditingController();

  final _descripcionController =
      TextEditingController();

  final _lugarController =
      TextEditingController();

  final _capacidadController =
      TextEditingController();

  DateTime? fechaSeleccionada;

  TimeOfDay? horaInicio;

  TimeOfDay? horaFin;

  bool requiereConfirmacion = true;

  bool controlBiometrico = true;

  Future<void> seleccionarFecha() async {

    final fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2035),
    );

    if (fecha != null) {
      setState(() {
        fechaSeleccionada = fecha;
      });
    }
  }
  Future<void> guardarEvento() async {

  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    return;
  }

  if (_nombreController.text.trim().isEmpty) {
    return;
  }

  await FirebaseFirestore.instance
      .collection('events')
      .add({

    "titulo":
        _nombreController.text.trim(),

    "descripcion":
        _descripcionController.text.trim(),

    "lugar":
        _lugarController.text.trim(),

    "capacidad":
        int.tryParse(
          _capacidadController.text,
        ) ??
        0,

    "fechaEvento":
        fechaSeleccionada,

    "horaInicio":
        horaInicio?.format(context),

    "horaFin":
        horaFin?.format(context),

    "requiereConfirmacion":
        requiereConfirmacion,

    "controlBiometrico":
        controlBiometrico,

    "createdBy":
        user.uid,

    "createdAt":
        FieldValue.serverTimestamp(),

    "estado":
        "activo",

    "totalInvitados":
        0,

    "totalAsistentes":
        0,
  });

  if (mounted) {

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content:
            Text("Evento creado"),
      ),
    );

    Navigator.pop(context);
  }
}

  Future<void> seleccionarHoraInicio() async {

    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (hora != null) {
      setState(() {
        horaInicio = hora;
      });
    }
  }

  Future<void> seleccionarHoraFin() async {

    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (hora != null) {
      setState(() {
        horaFin = hora;
      });
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: const Text("Crear Evento"),
      ),

      body: SingleChildScrollView(

        padding: const EdgeInsets.all(20),

        child: Column(

          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [

            const Icon(
              Icons.event_available,
              size: 100,
              color: Colors.blue,
            ),

            const SizedBox(height: 20),

            TextField(
              controller: _nombreController,
              decoration: InputDecoration(
                labelText: "Nombre del Evento",
                prefixIcon:
                    const Icon(Icons.event),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(15),
                ),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: _descripcionController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: "Descripción",
                prefixIcon:
                    const Icon(Icons.description),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(15),
                ),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: _lugarController,
              decoration: InputDecoration(
                labelText: "Lugar",
                prefixIcon:
                    const Icon(Icons.location_on),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(15),
                ),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: _capacidadController,
              keyboardType:
                  TextInputType.number,
              decoration: InputDecoration(
                labelText: "Capacidad Máxima",
                prefixIcon:
                    const Icon(Icons.people),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(15),
                ),
              ),
            ),

            const SizedBox(height: 25),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.calendar_month,
                ),
                title: const Text(
                  "Fecha del Evento",
                ),
                subtitle: Text(
                  fechaSeleccionada == null
                      ? "Seleccionar fecha"
                      : "${fechaSeleccionada!.day}/${fechaSeleccionada!.month}/${fechaSeleccionada!.year}",
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.edit_calendar,
                  ),
                  onPressed:
                      seleccionarFecha,
                ),
              ),
            ),

            const SizedBox(height: 10),

            Card(
              child: ListTile(
                leading:
                    const Icon(Icons.schedule),
                title: const Text(
                  "Hora de Inicio",
                ),
                subtitle: Text(
                  horaInicio == null
                      ? "Seleccionar hora"
                      : horaInicio!
                          .format(context),
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.access_time,
                  ),
                  onPressed:
                      seleccionarHoraInicio,
                ),
              ),
            ),

            const SizedBox(height: 10),

            Card(
              child: ListTile(
                leading:
                    const Icon(Icons.timer),
                title: const Text(
                  "Hora de Finalización",
                ),
                subtitle: Text(
                  horaFin == null
                      ? "Seleccionar hora"
                      : horaFin!
                          .format(context),
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.access_time_filled,
                  ),
                  onPressed:
                      seleccionarHoraFin,
                ),
              ),
            ),

            const SizedBox(height: 25),

            SwitchListTile(
              value: requiereConfirmacion,
              title: const Text(
                "Requiere Confirmación",
              ),
              subtitle: const Text(
                "Los invitados deberán confirmar asistencia",
              ),
              onChanged: (value) {

                setState(() {
                  requiereConfirmacion =
                      value;
                });

              },
            ),

            SwitchListTile(
              value: controlBiometrico,
              title: const Text(
                "Control Biométrico",
              ),
              subtitle: const Text(
                "Registrar ingreso mediante huella",
              ),
              onChanged: (value) {

                setState(() {
                  controlBiometrico =
                      value;
                });

              },
            ),

            const SizedBox(height: 30),

            SizedBox(
              height: 55,
              child: ElevatedButton.icon(
                onPressed: guardarEvento,
                icon:
                    const Icon(Icons.save),
                label: const Text(
                  "Crear Evento",
                  style: TextStyle(
                    fontSize: 18,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}