import 'package:flutter/material.dart';

import '../app.dart';
import '../estado/chat_controller.dart';

/// Punto de color y texto con el estado de la conexión (va en la cabecera).
class IndicadorEstado extends StatelessWidget {
  const IndicadorEstado({super.key, required this.estado, required this.nombre});

  final EstadoConexion estado;
  final String nombre;

  @override
  Widget build(BuildContext context) {
    final (color, texto) = switch (estado) {
      EstadoConexion.conectado => (Colores.conectado, 'En línea como $nombre'),
      EstadoConexion.conectando => (Colores.conectando, 'Conectando…'),
      EstadoConexion.desconectado => (Colores.desconectado, 'Sin conexión'),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            texto,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ),
      ],
    );
  }
}
