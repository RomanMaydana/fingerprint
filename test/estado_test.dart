import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingerprint/utils/estado.dart';

void main() {
  group('estadoColor', () {
    test('aceptado → verde', () {
      expect(estadoColor('aceptado'), Colors.green);
    });

    test('asistio → azul', () {
      expect(estadoColor('asistio'), Colors.blue);
    });

    test('rechazado → rojo', () {
      expect(estadoColor('rechazado'), Colors.red);
    });

    test('pendiente / null / desconocido → naranja', () {
      expect(estadoColor('pendiente'), Colors.orange);
      expect(estadoColor(null), Colors.orange);
      expect(estadoColor('otro'), Colors.orange);
    });
  });

  group('estadoIcon', () {
    test('mapea cada estado a su icono', () {
      expect(estadoIcon('aceptado'), Icons.check_circle);
      expect(estadoIcon('asistio'), Icons.how_to_reg);
      expect(estadoIcon('rechazado'), Icons.cancel);
      expect(estadoIcon('pendiente'), Icons.schedule);
      expect(estadoIcon(null), Icons.schedule);
    });
  });
}
