import 'dart:convert';

import '../modelos/mensaje.dart';

/// Lo que puede llegar del servidor. Es una clase "sealed": el compilador
/// obliga a tratar todos los casos en los switch.
sealed class EventoServidor {
  const EventoServidor();
}

/// Un mensaje nuevo o del historial (evento MENSAJE).
final class EventoMensaje extends EventoServidor {
  final Mensaje mensaje;
  const EventoMensaje(this.mensaje);
}

/// El servidor confirma que hemos entrado en la conversación (evento UNIDO).
final class EventoUnido extends EventoServidor {
  final String conversacionId;
  const EventoUnido(this.conversacionId);
}

/// Algo que enviamos no era válido (evento ERROR).
final class EventoError extends EventoServidor {
  final String codigo;
  final String descripcion;
  const EventoError(this.codigo, this.descripcion);
}

/// Traduce entre objetos Dart y el JSON del protocolo del chat
/// (el mismo que Protocolo.java en el servidor).
abstract final class Protocolo {
  /// {"evento":"UNIRSE","conversacionId":"...","usuarioId":"..."}
  static String unirse(String conversacionId, String usuarioId) => jsonEncode({
        'evento': 'UNIRSE',
        'conversacionId': conversacionId,
        'usuarioId': usuarioId,
      });

  /// {"evento":"ENVIAR","conversacionId":"...","texto":"..."}
  static String enviar(String conversacionId, String texto) => jsonEncode({
        'evento': 'ENVIAR',
        'conversacionId': conversacionId,
        'texto': texto,
      });

  /// Lee un texto recibido del servidor. Devuelve null si no es un evento
  /// del protocolo que conozcamos: así un dato raro nunca rompe la app.
  static EventoServidor? leer(String json) {
    try {
      final datos = jsonDecode(json);
      if (datos is! Map<String, dynamic>) return null;
      switch (datos['evento']) {
        case 'MENSAJE':
          final mensaje = datos['mensaje'];
          if (mensaje is! Map<String, dynamic>) return null;
          return EventoMensaje(Mensaje.desdeJson(mensaje));
        case 'UNIDO':
          return EventoUnido(datos['conversacionId'] as String? ?? '');
        case 'ERROR':
          return EventoError(
            datos['codigo'] as String? ?? 'ERROR',
            datos['mensaje'] as String? ?? '',
          );
        default:
          return null;
      }
    } catch (_) {
      return null; // JSON mal formado o campos con un tipo inesperado
    }
  }
}
