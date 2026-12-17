import '../modelos/mensaje.dart';

/// Lo que se pinta en la lista del chat: separadores de día y mensajes.
sealed class ElementoLista {
  const ElementoLista();
}

/// "Hoy", "Ayer" o una fecha, entre mensajes de días distintos.
final class SeparadorDia extends ElementoLista {
  final String texto;
  const SeparadorDia(this.texto);
}

/// Un mensaje, con lo necesario para dibujarlo.
final class FilaMensaje extends ElementoLista {
  final Mensaje mensaje;
  final bool mio;

  /// true si es el primero de varios seguidos de la misma persona:
  /// solo ese muestra el avatar y el nombre.
  final bool primeroDelGrupo;

  const FilaMensaje(this.mensaje, {required this.mio, required this.primeroDelGrupo});
}

const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

/// Nombre del día para el separador. [hoy] se puede pasar en las pruebas.
String nombreDelDia(DateTime fecha, {DateTime? hoy}) {
  final ahora = hoy ?? DateTime.now();
  final dia = DateTime(fecha.year, fecha.month, fecha.day);
  final diaHoy = DateTime(ahora.year, ahora.month, ahora.day);
  final diferencia = diaHoy.difference(dia).inDays;
  if (diferencia == 0) return 'Hoy';
  if (diferencia == 1) return 'Ayer';
  final texto = '${fecha.day} de ${_meses[fecha.month - 1]}';
  return fecha.year == ahora.year ? texto : '$texto de ${fecha.year}';
}

/// Convierte la lista de mensajes en lo que se pinta: añade separadores de día
/// y marca qué mensajes empiezan un grupo. Es una función pura (sin estado),
/// así que se puede probar sin pantalla.
List<ElementoLista> construirElementos(
  List<Mensaje> mensajes, {
  required String nombre,
  DateTime? hoy,
}) {
  final elementos = <ElementoLista>[];
  DateTime? diaAnterior;
  String? emisorAnterior;

  for (final mensaje in mensajes) {
    final fecha = mensaje.fechaLocal;
    if (fecha != null) {
      final dia = DateTime(fecha.year, fecha.month, fecha.day);
      if (dia != diaAnterior) {
        elementos.add(SeparadorDia(nombreDelDia(fecha, hoy: hoy)));
        diaAnterior = dia;
        emisorAnterior = null; // tras un separador, el grupo empieza de nuevo
      }
    }
    elementos.add(FilaMensaje(
      mensaje,
      mio: mensaje.emisorId == nombre,
      primeroDelGrupo: mensaje.emisorId != emisorAnterior,
    ));
    emisorAnterior = mensaje.emisorId;
  }
  return elementos;
}
