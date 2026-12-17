import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../config.dart';
import '../estado/chat_controller.dart';
import '../estado/elementos_lista.dart';
import '../servicios/conexion_chat.dart';
import '../widgets/burbuja_mensaje.dart';
import '../widgets/fondo_cuaderno.dart';
import '../widgets/indicador_estado.dart';

/// Pantalla 2: la conversación. Solo pinta lo que dice el ChatController
/// y le pasa lo que hace el usuario; no sabe nada del WebSocket.
class PantallaChat extends StatefulWidget {
  const PantallaChat({
    super.key,
    required this.nombre,
    required this.conversacion,
    required this.crearConexion,
  });

  final String nombre;
  final String conversacion;

  /// Cómo crear la conexión (WebSocket en la app, una falsa en las pruebas).
  final ConexionChat Function() crearConexion;

  @override
  State<PantallaChat> createState() => _PantallaChatState();
}

class _PantallaChatState extends State<PantallaChat> {
  late final ChatController _chat;
  late final StreamSubscription<String> _suscripcionErrores;
  final _texto = TextEditingController();
  final _scroll = ScrollController();
  int _mensajesPintados = 0;

  @override
  void initState() {
    super.initState();
    _chat = ChatController(
      nombre: widget.nombre,
      conversacion: widget.conversacion,
      crearConexion: widget.crearConexion,
    );
    _chat.addListener(_alCambiarChat);
    _suscripcionErrores = _chat.errores.listen(_mostrarAviso);
    _chat.conectar();
  }

  @override
  void dispose() {
    _suscripcionErrores.cancel();
    _chat.removeListener(_alCambiarChat);
    _chat.dispose(); // cierra la conexión
    _texto.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Si llegan mensajes nuevos y estábamos abajo (o el último es mío), bajamos.
  void _alCambiarChat() {
    final mensajes = _chat.mensajes;
    if (mensajes.length == _mensajesPintados) return;
    final estabaAbajo = !_scroll.hasClients ||
        _scroll.position.maxScrollExtent - _scroll.position.pixels < 120;
    final ultimoEsMio = mensajes.isNotEmpty && _chat.esMio(mensajes.last);
    _mensajesPintados = mensajes.length;
    if (estabaAbajo || ultimoEsMio) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      });
    }
  }

  void _mostrarAviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  void _enviar() {
    if (_chat.enviar(_texto.text)) _texto.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _chat,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.conversacion, style: const TextStyle(fontWeight: FontWeight.bold)),
              IndicadorEstado(estado: _chat.estado, nombre: widget.nombre),
            ],
          ),
          actions: [
            if (_chat.estado == EstadoConexion.desconectado)
              IconButton(
                tooltip: 'Reconectar',
                icon: const Icon(Icons.refresh),
                onPressed: _chat.conectar,
              ),
          ],
        ),
        body: Column(
          children: [
            Expanded(child: FondoCuaderno(child: _contenido())),
            _barraEnvio(),
          ],
        ),
      ),
    );
  }

  Widget _contenido() {
    final mensajes = _chat.mensajes;
    if (mensajes.isEmpty) return _estadoVacio();

    final elementos = construirElementos(mensajes, nombre: widget.nombre);
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      itemCount: elementos.length,
      itemBuilder: (context, i) => switch (elementos[i]) {
        SeparadorDia(:final texto) => EtiquetaDia(texto: texto),
        FilaMensaje(:final mensaje, :final mio, :final primeroDelGrupo) => BurbujaMensaje(
            mensaje: mensaje,
            mio: mio,
            primeroDelGrupo: primeroDelGrupo,
          ),
      },
    );
  }

  /// Qué se ve cuando aún no hay mensajes, según el estado de la conexión.
  Widget _estadoVacio() {
    final Widget contenido = switch (_chat.estado) {
      EstadoConexion.conectando => const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
            SizedBox(height: 16),
            Text(
              'Conectando con el servidor…\nSi estaba dormido, puede tardar hasta un minuto.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      EstadoConexion.desconectado => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 40, color: Colores.desconectado),
            const SizedBox(height: 12),
            const Text('No hay conexión con el servidor.'),
            const SizedBox(height: 12),
            FilledButton.tonal(onPressed: _chat.conectar, child: const Text('Reintentar')),
          ],
        ),
      EstadoConexion.conectado => const Text(
          'Aún no hay mensajes aquí.\nEscribe el primero.',
          textAlign: TextAlign.center,
        ),
    };
    return Center(
      child: Padding(padding: const EdgeInsets.all(24), child: contenido),
    );
  }

  Widget _barraEnvio() {
    final conectado = _chat.estado == EstadoConexion.conectado;
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _texto,
                  enabled: conectado,
                  maxLength: maxCaracteresMensaje,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _enviar(),
                  decoration: InputDecoration(
                    hintText: conectado ? 'Escribe un mensaje' : 'Esperando conexión…',
                    counterText: '',
                    fillColor: Colores.papel,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Enviar',
                onPressed: conectado ? _enviar : null,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
