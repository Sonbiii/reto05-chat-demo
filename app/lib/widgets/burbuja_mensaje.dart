import 'package:flutter/material.dart';

import '../app.dart';
import '../modelos/mensaje.dart';

/// Color fijo para cada nombre: la misma persona siempre tiene el mismo color.
Color colorDePersona(String nombre) {
  var tono = 0;
  for (final c in nombre.runes) {
    tono = (tono * 31 + c) % 360;
  }
  return HSLColor.fromAHSL(1, tono.toDouble(), 0.45, 0.42).toColor();
}

/// Círculo con la inicial de la persona.
class AvatarPersona extends StatelessWidget {
  const AvatarPersona({super.key, required this.nombre});

  final String nombre;

  @override
  Widget build(BuildContext context) {
    final inicial = nombre.trim().isEmpty ? '?' : String.fromCharCode(nombre.trim().runes.first).toUpperCase();
    return CircleAvatar(
      radius: 16,
      backgroundColor: colorDePersona(nombre),
      child: Text(
        inicial,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
      ),
    );
  }
}

/// Un mensaje del chat: los míos a la derecha en amarillo tiza; los de los
/// demás a la izquierda, con avatar y nombre al empezar cada grupo.
class BurbujaMensaje extends StatelessWidget {
  const BurbujaMensaje({
    super.key,
    required this.mensaje,
    required this.mio,
    required this.primeroDelGrupo,
  });

  final Mensaje mensaje;
  final bool mio;
  final bool primeroDelGrupo;

  @override
  Widget build(BuildContext context) {
    final estiloHora = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: mio ? Colores.textoTiza : Colors.black54,
        );
    final burbuja = Container(
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      decoration: BoxDecoration(
        color: mio ? Colores.tiza : Colors.white,
        border: Border.all(color: mio ? const Color(0xFFE2CB5C) : const Color(0xFFD3DDD7)),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(mio ? 16 : 4),
          bottomRight: Radius.circular(mio ? 4 : 16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!mio && primeroDelGrupo)
            Text(
              mensaje.emisorId,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: colorDePersona(mensaje.emisorId),
              ),
            ),
          Text(
            mensaje.texto,
            style: TextStyle(color: mio ? Colores.textoTiza : Colors.black87, fontSize: 15),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Text(mensaje.hora, style: estiloHora),
          ),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: primeroDelGrupo ? 10 : 2),
      child: Row(
        mainAxisAlignment: mio ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mio) ...[
            // El hueco se reserva siempre para que el grupo quede alineado.
            SizedBox(
              width: 32,
              child: primeroDelGrupo ? AvatarPersona(nombre: mensaje.emisorId) : null,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(child: burbuja),
        ],
      ),
    );
  }
}

/// "Hoy", "Ayer"... entre mensajes de días distintos.
class EtiquetaDia extends StatelessWidget {
  const EtiquetaDia({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 14, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFD3DDD7)),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(texto, style: const TextStyle(fontSize: 12, color: Colors.black54)),
      ),
    );
  }
}
