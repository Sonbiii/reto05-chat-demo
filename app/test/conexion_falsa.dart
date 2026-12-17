import 'dart:async';

import 'package:udit_chat/servicios/conexion_chat.dart';

/// Conexión de mentira para las pruebas: no usa la red. Guarda lo que la app
/// envía y deja "recibir" lo que queramos como si viniera del servidor.
class ConexionFalsa implements ConexionChat {
  ConexionFalsa({this.fallarAlAbrir = false});

  final bool fallarAlAbrir;
  final List<String> enviados = [];
  final StreamController<String> _entrada = StreamController<String>();
  bool cerrada = false;

  @override
  Future<void> abrir() async {
    if (fallarAlAbrir) throw StateError('Servidor no disponible');
  }

  @override
  Stream<String> get entrantes => _entrada.stream;

  @override
  void enviar(String json) => enviados.add(json);

  @override
  Future<void> cerrar() async {
    cerrada = true;
  }

  /// Simula que el servidor nos manda este JSON.
  void recibir(String json) => _entrada.add(json);

  /// Simula que el servidor corta la conexión.
  void cortar() => _entrada.close();
}

/// JSON de un MENSAJE tal como lo envía el servidor Java.
String mensajeJson(String id, String emisor, String texto,
        {String enviadoEn = '2026-12-17T15:30:00Z'}) =>
    '{"evento":"MENSAJE","mensaje":{"id":"$id","conversacionId":"con-general",'
    '"emisorId":"$emisor","texto":"$texto","enviadoEn":"$enviadoEn"}}';

const unidoJson = '{"evento":"UNIDO","conversacionId":"con-general"}';
