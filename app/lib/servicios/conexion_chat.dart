import 'package:web_socket_channel/web_socket_channel.dart';

/// Una conexión con el servidor de chat, vista desde la app.
///
/// Es una interfaz, igual que CanalCliente en el servidor Java: el controlador
/// sabe QUÉ puede hacer (abrir, recibir, enviar, cerrar) pero no CÓMO.
/// En la app se usa ConexionWebSocket; en las pruebas, una conexión falsa
/// que no necesita red.
abstract interface class ConexionChat {
  /// Abre la conexión. Lanza una excepción si no se puede conectar.
  Future<void> abrir();

  /// Los textos (JSON) que llegan del servidor. Termina cuando se corta.
  Stream<String> get entrantes;

  /// Envía un texto (JSON) al servidor.
  void enviar(String json);

  /// Cierra la conexión.
  Future<void> cerrar();
}

/// Conexión real por WebSocket (sirve igual en Android y en la web).
class ConexionWebSocket implements ConexionChat {
  ConexionWebSocket(this.servidor);

  final Uri servidor;
  WebSocketChannel? _canal;

  /// Render (plan gratuito) duerme el servidor si nadie lo usa:
  /// despertarlo puede tardar cerca de un minuto.
  static const tiempoMaximoConexion = Duration(seconds: 90);

  @override
  Future<void> abrir() async {
    final canal = WebSocketChannel.connect(servidor);
    _canal = canal;
    await canal.ready.timeout(tiempoMaximoConexion);
  }

  @override
  Stream<String> get entrantes {
    final canal = _canal;
    if (canal == null) return const Stream<String>.empty();
    // El servidor solo manda texto; cualquier otra cosa se ignora.
    return canal.stream.where((dato) => dato is String).cast<String>();
  }

  @override
  void enviar(String json) => _canal?.sink.add(json);

  @override
  Future<void> cerrar() async {
    final canal = _canal;
    _canal = null;
    if (canal == null) return;
    try {
      await canal.sink.close().timeout(const Duration(seconds: 2));
    } catch (_) {
      // Si la conexión ya estaba rota, cerrarla puede fallar: no importa.
    }
  }
}
