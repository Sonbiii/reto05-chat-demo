import 'package:flutter_test/flutter_test.dart';
import 'package:udit_chat/estado/elementos_lista.dart';
import 'package:udit_chat/modelos/mensaje.dart';

Mensaje _m(String id, String emisor, DateTime fecha) => Mensaje(
      id: id,
      conversacionId: 'con-general',
      emisorId: emisor,
      texto: 'texto $id',
      enviadoEn: fecha.toUtc().toIso8601String(),
    );

void main() {
  final hoy = DateTime(2026, 12, 17, 18);

  test('nombreDelDia dice Hoy, Ayer o la fecha', () {
    expect(nombreDelDia(DateTime(2026, 12, 17, 9), hoy: hoy), 'Hoy');
    expect(nombreDelDia(DateTime(2026, 12, 16, 23), hoy: hoy), 'Ayer');
    expect(nombreDelDia(DateTime(2026, 12, 3, 10), hoy: hoy), '3 de diciembre');
    expect(nombreDelDia(DateTime(2025, 5, 1, 10), hoy: hoy), '1 de mayo de 2025');
  });

  test('añade separadores de día y agrupa mensajes seguidos de la misma persona', () {
    final mensajes = [
      _m('1', 'luis', DateTime(2026, 12, 16, 10)),
      _m('2', 'luis', DateTime(2026, 12, 17, 10)),
      _m('3', 'luis', DateTime(2026, 12, 17, 10, 1)),
      _m('4', 'ana', DateTime(2026, 12, 17, 10, 2)),
    ];

    final elementos = construirElementos(mensajes, nombre: 'ana', hoy: hoy);

    expect(elementos.map((e) => e.runtimeType.toString()), [
      'SeparadorDia', 'FilaMensaje', 'SeparadorDia', 'FilaMensaje', 'FilaMensaje', 'FilaMensaje',
    ]);
    expect((elementos[0] as SeparadorDia).texto, 'Ayer');
    expect((elementos[2] as SeparadorDia).texto, 'Hoy');

    final filas = elementos.whereType<FilaMensaje>().toList();
    // Tras un separador, el grupo empieza de nuevo.
    expect(filas.map((f) => f.primeroDelGrupo), [true, true, false, true]);
    expect(filas.map((f) => f.mio), [false, false, false, true]);
  });
}
