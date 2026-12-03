import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Dirección del servidor de chat. Se elige al compilar el APK:
///   flutter build apk --dart-define=SERVIDOR=wss://tu-servicio.onrender.com
/// Si no se indica, se usa ws://10.0.2.2:8080, que en el emulador de Android
/// es "el localhost del PC". También se puede cambiar en la pantalla de entrada.
const String servidorPorDefecto =
    String.fromEnvironment('SERVIDOR', defaultValue: 'ws://10.0.2.2:8080');

void main() => runApp(const UditChatApp());

class UditChatApp extends StatelessWidget {
  const UditChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UDIT Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const PantallaEntrada(),
    );
  }
}

// ---------------------------------------------------------------------------
// Modelo: el mismo Mensaje que en Java (record Mensaje).
// ---------------------------------------------------------------------------

class Mensaje {
  final String id;
  final String conversacionId;
  final String emisorId;
  final String texto;
  final String enviadoEn; // fecha UTC en ISO 8601, la pone el servidor

  const Mensaje({
    required this.id,
    required this.conversacionId,
    required this.emisorId,
    required this.texto,
    required this.enviadoEn,
  });

  /// Convierte el objeto "mensaje" del JSON del servidor en un Mensaje.
  factory Mensaje.desdeJson(Map<String, dynamic> json) {
    return Mensaje(
      id: json['id'] as String,
      conversacionId: json['conversacionId'] as String,
      emisorId: json['emisorId'] as String,
      texto: json['texto'] as String,
      enviadoEn: json['enviadoEn'] as String,
    );
  }

  /// Hora local (HH:mm) a partir de la fecha UTC del servidor.
  String get hora {
    final fecha = DateTime.tryParse(enviadoEn)?.toLocal();
    if (fecha == null) return '';
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${dos(fecha.hour)}:${dos(fecha.minute)}';
  }
}

// ---------------------------------------------------------------------------
// Pantalla 1: nombre, conversación y servidor.
// ---------------------------------------------------------------------------

class PantallaEntrada extends StatefulWidget {
  const PantallaEntrada({super.key});

  @override
  State<PantallaEntrada> createState() => _PantallaEntradaState();
}

class _PantallaEntradaState extends State<PantallaEntrada> {
  final _nombre = TextEditingController();
  final _conversacion = TextEditingController(text: 'con-general');
  final _servidor = TextEditingController(text: servidorPorDefecto);
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _conversacion.dispose();
    _servidor.dispose();
    super.dispose();
  }

  void _entrar() {
    final nombre = _nombre.text.trim();
    final conversacion = _conversacion.text.trim();
    final servidor = _servidor.text.trim();
    if (nombre.isEmpty || conversacion.isEmpty || servidor.isEmpty) {
      setState(() => _error = 'Rellena nombre, conversación y servidor');
      return;
    }
    if (!servidor.startsWith('ws://') && !servidor.startsWith('wss://')) {
      setState(() => _error = 'El servidor debe empezar por ws:// o wss://');
      return;
    }
    setState(() => _error = null);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PantallaChat(
        servidor: servidor,
        nombre: nombre,
        conversacion: conversacion,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('UDIT Chat')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextField(
              controller: _nombre,
              decoration: const InputDecoration(
                labelText: 'Tu nombre',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _conversacion,
              decoration: const InputDecoration(
                labelText: 'Conversación',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _servidor,
              decoration: const InputDecoration(
                labelText: 'Servidor',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
              onSubmitted: (_) => _entrar(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: _entrar, child: const Text('Entrar')),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pantalla 2: el chat. Hace lo mismo que prueba-websocket.html.
// ---------------------------------------------------------------------------

class PantallaChat extends StatefulWidget {
  final String servidor;
  final String nombre;
  final String conversacion;

  const PantallaChat({
    super.key,
    required this.servidor,
    required this.nombre,
    required this.conversacion,
  });

  @override
  State<PantallaChat> createState() => _PantallaChatState();
}

class _PantallaChatState extends State<PantallaChat> {
  WebSocketChannel? _canal;
  StreamSubscription<dynamic>? _suscripcion;
  final List<Mensaje> _mensajes = [];
  // Ids ya mostrados: si un mensaje llega dos veces (historial + directo), se pinta una sola.
  final Set<String> _ids = {};
  final _texto = TextEditingController();
  final _scroll = ScrollController();
  bool _conectado = false;
  String _estado = 'Conectando...';

  @override
  void initState() {
    super.initState();
    _conectar();
  }

  @override
  void dispose() {
    _cerrarCanal();
    _texto.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _cerrarCanal() {
    _suscripcion?.cancel();
    _suscripcion = null;
    // ignore(): si la conexión ya había fallado, cerrar puede dar error y no importa.
    _canal?.sink.close().ignore();
    _canal = null;
  }

  Future<void> _conectar() async {
    _cerrarCanal();
    setState(() {
      _conectado = false;
      // Render (plan gratuito) duerme el servidor si nadie lo usa: tarda en despertar.
      _estado = 'Conectando... (la primera vez puede tardar hasta un minuto)';
    });
    final canal = WebSocketChannel.connect(Uri.parse(widget.servidor));
    _canal = canal;
    try {
      await canal.ready.timeout(const Duration(seconds: 90));
    } catch (_) {
      if (!mounted || _canal != canal) return;
      _cerrarCanal();
      setState(() => _estado = 'No se pudo conectar con el servidor');
      return;
    }
    if (!mounted || _canal != canal) return;

    _suscripcion = canal.stream.listen(
      _alRecibir,
      onError: (_) => _alCerrar(),
      onDone: _alCerrar,
    );
    // Lo primero siempre es UNIRSE: sin esto el servidor responde NO_PARTICIPANTE.
    canal.sink.add(jsonEncode({
      'evento': 'UNIRSE',
      'conversacionId': widget.conversacion,
      'usuarioId': widget.nombre,
    }));
    setState(() {
      _conectado = true;
      _estado = 'Conectado como ${widget.nombre}';
    });
  }

  /// Llega un texto del servidor: es un JSON del protocolo.
  void _alRecibir(dynamic datos) {
    if (!mounted) return;
    final Map<String, dynamic> json;
    try {
      json = jsonDecode(datos as String) as Map<String, dynamic>;
    } catch (_) {
      return; // no es un JSON del protocolo: lo ignoramos
    }

    switch (json['evento']) {
      case 'MENSAJE':
        final Mensaje mensaje;
        try {
          mensaje = Mensaje.desdeJson(json['mensaje'] as Map<String, dynamic>);
        } catch (_) {
          return;
        }
        if (!_ids.add(mensaje.id)) return; // ya lo teníamos
        setState(() => _mensajes.add(mensaje));
        _bajarAlFinal();
      case 'UNIDO':
        setState(() =>
            _estado = 'En ${json['conversacionId']} como ${widget.nombre}');
      case 'ERROR':
        _avisar('${json['codigo']}: ${json['mensaje']}');
    }
  }

  void _alCerrar() {
    if (!mounted) return;
    setState(() {
      _conectado = false;
      _estado = 'Desconectado. Pulsa el botón para reconectar.';
    });
  }

  void _enviar() {
    final texto = _texto.text;
    final canal = _canal;
    if (texto.trim().isEmpty || !_conectado || canal == null) return;
    canal.sink.add(jsonEncode({
      'evento': 'ENVIAR',
      'conversacionId': widget.conversacion,
      'texto': texto,
    }));
    _texto.clear();
  }

  void _avisar(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  /// Después de pintar, baja la lista hasta el último mensaje.
  void _bajarAlFinal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.conversacion),
        actions: [
          if (!_conectado)
            IconButton(
              tooltip: 'Reconectar',
              icon: const Icon(Icons.refresh),
              onPressed: _conectar,
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(28),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 16, right: 16),
            child: Text(
              _estado,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              itemCount: _mensajes.length,
              itemBuilder: (context, i) =>
                  _burbuja(_mensajes[i], colores),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _texto,
                      enabled: _conectado,
                      maxLength: 1000, // el mismo límite que valida el servidor
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _enviar(),
                      decoration: const InputDecoration(
                        hintText: 'Escribe un mensaje',
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Enviar',
                    onPressed: _conectado ? _enviar : null,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Mis mensajes a la derecha; los de los demás a la izquierda con su nombre.
  Widget _burbuja(Mensaje m, ColorScheme colores) {
    final mio = m.emisorId == widget.nombre;
    return Align(
      alignment: mio ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: mio ? colores.primaryContainer : colores.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mio)
              Text(m.emisorId,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(m.texto),
            const SizedBox(height: 2),
            Text(m.hora, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
