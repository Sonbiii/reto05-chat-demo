/// Un mensaje del chat. Es el mismo que el record Mensaje del servidor Java:
/// el id, la fecha y el emisor los pone siempre el servidor.
class Mensaje {
  final String id;
  final String conversacionId;
  final String emisorId;
  final String texto;

  /// Fecha en UTC y formato ISO 8601, tal como la envía el servidor.
  final String enviadoEn;

  const Mensaje({
    required this.id,
    required this.conversacionId,
    required this.emisorId,
    required this.texto,
    required this.enviadoEn,
  });

  /// Convierte el objeto "mensaje" del JSON del servidor. Lanza un error si
  /// falta algún campo (quien lo llama lo trata como un mensaje inválido).
  factory Mensaje.desdeJson(Map<String, dynamic> json) {
    return Mensaje(
      id: json['id'] as String,
      conversacionId: json['conversacionId'] as String,
      emisorId: json['emisorId'] as String,
      texto: json['texto'] as String,
      enviadoEn: json['enviadoEn'] as String,
    );
  }

  /// Fecha en la hora local del móvil, o null si no se puede leer.
  DateTime? get fechaLocal => DateTime.tryParse(enviadoEn)?.toLocal();

  /// Hora local (HH:mm) para mostrar en la burbuja.
  String get hora {
    final fecha = fechaLocal;
    if (fecha == null) return '';
    return '${_dosCifras(fecha.hour)}:${_dosCifras(fecha.minute)}';
  }

  static String _dosCifras(int n) => n.toString().padLeft(2, '0');
}
