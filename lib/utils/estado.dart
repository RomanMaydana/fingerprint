import 'package:flutter/material.dart';

/// Color asociado al estado de una invitación.
Color estadoColor(String? estado) {
  switch (estado) {
    case "aceptado":
      return Colors.green;

    case "asistio":
      return Colors.blue;

    case "rechazado":
      return Colors.red;

    default:
      return Colors.orange;
  }
}

/// Icono asociado al estado de una invitación.
IconData estadoIcon(String? estado) {
  switch (estado) {
    case "aceptado":
      return Icons.check_circle;

    case "asistio":
      return Icons.how_to_reg;

    case "rechazado":
      return Icons.cancel;

    default:
      return Icons.schedule;
  }
}
