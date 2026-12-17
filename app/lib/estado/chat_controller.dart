import 'dart:async';

import 'package:flutter/foundation.dart';

import '../modelos/mensaje.dart';
import '../servicios/conexion_chat.dart';
import '../servicios/protocolo.dart';

/// En qué punto está la conexión con el servidor.
enum EstadoConexion { desconectado, conectando, conectado }

/// El estado del chat y su lógica, separados de la interfaz.
///
/// Es un ChangeNotifier: cuando algo cambia (llega un mensaje, se conecta,
/// se corta...) llama a notifyListeners() y la pantalla se vuelve a pintar
/// sola con ListenableBuilder. La pantalla nunca toca el WebSocket.
class ChatController extends ChangeNotifier {
  ChatController({
    required this.nombre,
    required this.conversacion,
    required ConexionChat Function() crearConexion,
  }) : _crearConexion = crearConexion;

  final String nombre;
  final String conversacion;
  final ConexionChat Function() _crearConexion;

  ConexionChat? _conexion;
  StreamSubscription<String>? _suscripcion;
  final List<Mensaje> _mensajes = [];
  // Ids ya recibidos: si un mensaje llega dos veces (historial + directo), se guarda una.
  final Set<String> _ids = {};
  final StreamController<String> _errores = StreamController<String>.broadcast();

  EstadoConexion _estado = EstadoConexion.desconectado;
  bool _unido = false;
  bool _liberado = false;

  /// Mensajes en orden de llegada (copia de solo lectura).
  List<Mensaje> get mensajes => List.unmodifiable(_mensajes);

  EstadoConexion get estado => _estado;

  /// true cuando el servidor ha confirmado la entrada (evento UNIDO).
  bool get unido => _unido;

  /// Avisos para mostrar una sola vez (por ejemplo en un SnackBar).
  Stream<String> get errores => _errores.stream;

  /// Conecta (o reconecta) y se une a la conversación.
  Future<void> conectar() async {
    await _soltarConexion();
    final conexion = _crearConexion();
    _conexion = conexion;
    _unido = false;
    _cambiarEstado(EstadoConexion.conectando);

    try {
      await conexion.abrir();
    } catch (_) {
      if (_conexion != conexion || _liberado) return;
      await _soltarConexion();
      _avisar('No se pudo conectar con el servidor. Comprueba la conexión y reintenta.');
      _cambiarEstado(EstadoConexion.desconectado);
      return;
    }
    // Mientras esperábamos, quizá se cerró la pantalla o se pidió otra conexión.
    if (_conexion != conexion || _liberado) return;

    _suscripcion = conexion.entrantes.listen(
      _alRecibir,
      onError: (Object _) => _alCortarse(conexion),
      onDone: () => _alCortarse(conexion),
    );
    // Lo primero siempre es UNIRSE: sin esto el servidor responde NO_PARTICIPANTE.
    conexion.enviar(Protocolo.unirse(conversacion, nombre));
    _cambiarEstado(EstadoConexion.conectado);
  }

  /// Envía un mensaje. Devuelve false si no se ha podido (vacío o sin conexión).
  bool enviar(String texto) {
    final conexion = _conexion;
    if (texto.trim().isEmpty || _estado != EstadoConexion.conectado || conexion == null) {
      return false;
    }
    conexion.enviar(Protocolo.enviar(conversacion, texto));
    return true;
  }

  /// true si el mensaje lo ha escrito este usuario.
  bool esMio(Mensaje mensaje) => mensaje.emisorId == nombre;

  void _alRecibir(String json) {
    final evento = Protocolo.leer(json);
    switch (evento) {
      case EventoMensaje(:final mensaje):
        if (!_ids.add(mensaje.id)) return; // repetido
        _mensajes.add(mensaje);
        _notificar();
      case EventoUnido():
        _unido = true;
        _notificar();
      case EventoError(:final descripcion, :final codigo):
        _avisar(descripcion.isEmpty ? codigo : descripcion);
      case null:
        return; // algo que no es del protocolo: se ignora
    }
  }

  void _alCortarse(ConexionChat conexion) {
    if (_conexion != conexion) return; // es una conexión antigua: no importa
    _conexion = null;
    _suscripcion = null;
    _unido = false;
    _cambiarEstado(EstadoConexion.desconectado);
  }

  Future<void> _soltarConexion() async {
    final conexion = _conexion;
    _conexion = null;
    final suscripcion = _suscripcion;
    _suscripcion = null;
    await suscripcion?.cancel();
    await conexion?.cerrar();
  }

  void _cambiarEstado(EstadoConexion nuevo) {
    _estado = nuevo;
    _notificar();
  }

  void _avisar(String texto) {
    if (!_liberado) _errores.add(texto);
  }

  void _notificar() {
    // Tras dispose() ya no se puede avisar a nadie.
    if (!_liberado) notifyListeners();
  }

  @override
  void dispose() {
    _liberado = true;
    _soltarConexion();
    _errores.close();
    super.dispose();
  }
}
