import 'package:flutter/material.dart';

import '../app.dart';
import '../config.dart';
import '../servicios/conexion_chat.dart';
import '../widgets/fondo_cuaderno.dart';
import 'pantalla_chat.dart';

/// Pantalla 1: el usuario se identifica y elige la conversación.
class PantallaEntrada extends StatefulWidget {
  const PantallaEntrada({super.key});

  @override
  State<PantallaEntrada> createState() => _PantallaEntradaState();
}

class _PantallaEntradaState extends State<PantallaEntrada> {
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _conversacion = TextEditingController(text: conversacionPorDefecto);
  final _servidor = TextEditingController(text: servidorPorDefecto);

  @override
  void dispose() {
    _nombre.dispose();
    _conversacion.dispose();
    _servidor.dispose();
    super.dispose();
  }

  void _entrar() {
    if (!_formulario.currentState!.validate()) return;
    final servidor = Uri.parse(_servidor.text.trim());
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PantallaChat(
        nombre: _nombre.text.trim(),
        conversacion: _conversacion.text.trim(),
        crearConexion: () => ConexionWebSocket(servidor),
      ),
    ));
  }

  String? _obligatorio(String? valor, String mensaje) =>
      (valor == null || valor.trim().isEmpty) ? mensaje : null;

  String? _validarServidor(String? valor) {
    final texto = valor?.trim() ?? '';
    if (!texto.startsWith('ws://') && !texto.startsWith('wss://')) {
      return 'Debe empezar por ws:// o wss://';
    }
    return Uri.tryParse(texto)?.host.isNotEmpty == true ? null : 'Dirección no válida';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FondoCuaderno(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formulario,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'UDIT\nChat',
                        style: Theme.of(context).textTheme.displayMedium?.copyWith(
                              color: Colores.pizarra,
                              fontWeight: FontWeight.w800,
                              height: 0.95,
                            ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Habla con tu clase en tiempo real. Los mensajes se guardan, '
                        'así que verás lo que se dijo antes de que entraras.',
                        style: TextStyle(color: Colors.black54, fontSize: 15),
                      ),
                      const SizedBox(height: 28),
                      TextFormField(
                        controller: _nombre,
                        maxLength: 40,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Tu nombre',
                          hintText: 'Cómo te verán los demás',
                          counterText: '',
                        ),
                        validator: (v) => _obligatorio(v, 'Escribe tu nombre para que los demás sepan quién eres'),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _conversacion,
                        maxLength: 60,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(labelText: 'Conversación', counterText: ''),
                        validator: (v) => _obligatorio(v, 'Escribe el nombre de la conversación'),
                        onFieldSubmitted: (_) => _entrar(),
                      ),
                      const SizedBox(height: 8),
                      Theme(
                        // Sin las líneas que ExpansionTile dibuja por defecto.
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: const Text('Servidor', style: TextStyle(fontSize: 14)),
                          subtitle: Text(
                            _servidor.text,
                            style: const TextStyle(fontSize: 12, color: Colors.black54),
                            overflow: TextOverflow.ellipsis,
                          ),
                          children: [
                            TextFormField(
                              controller: _servidor,
                              keyboardType: TextInputType.url,
                              decoration: const InputDecoration(labelText: 'Dirección del servidor'),
                              validator: _validarServidor,
                              onChanged: (_) => setState(() {}),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: _entrar,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Entrar al chat', style: TextStyle(fontSize: 16)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
