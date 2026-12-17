import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:udit_chat/servicios/protocolo.dart';

import 'conexion_falsa.dart';

void main() {
  group('Protocolo', () {
    test('UNIRSE y ENVIAR llevan los campos que espera el servidor', () {
      final unirse = jsonDecode(Protocolo.unirse('con-general', 'ana')) as Map<String, dynamic>;
      expect(unirse, {'evento': 'UNIRSE', 'conversacionId': 'con-general', 'usuarioId': 'ana'});

      final enviar = jsonDecode(Protocolo.enviar('con-general', 'Hola "clase"')) as Map<String, dynamic>;
      expect(enviar, {'evento': 'ENVIAR', 'conversacionId': 'con-general', 'texto': 'Hola "clase"'});
    });

    test('lee un MENSAJE del servidor', () {
      final evento = Protocolo.leer(mensajeJson('msg-1', 'ana', 'Hola'));
      expect(evento, isA<EventoMensaje>());
      final mensaje = (evento as EventoMensaje).mensaje;
      expect(mensaje.id, 'msg-1');
      expect(mensaje.emisorId, 'ana');
      expect(mensaje.texto, 'Hola');
      expect(mensaje.hora, matches(RegExp(r'^\d\d:\d\d$')));
    });

    test('lee UNIDO y ERROR', () {
      expect(Protocolo.leer(unidoJson), isA<EventoUnido>());
      final error = Protocolo.leer(
        '{"evento":"ERROR","codigo":"NO_PARTICIPANTE","mensaje":"Primero únete"}',
      );
      expect(error, isA<EventoError>());
      expect((error as EventoError).codigo, 'NO_PARTICIPANTE');
      expect(error.descripcion, 'Primero únete');
    });

    test('lo que no es del protocolo se ignora sin romper la app', () {
      expect(Protocolo.leer('esto no es json'), isNull);
      expect(Protocolo.leer('[1,2,3]'), isNull);
      expect(Protocolo.leer('{"evento":"BAILAR"}'), isNull);
      expect(Protocolo.leer('{"evento":"MENSAJE","mensaje":{"id":1}}'), isNull);
    });
  });
}
