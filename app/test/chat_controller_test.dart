import 'package:flutter_test/flutter_test.dart';
import 'package:udit_chat/estado/chat_controller.dart';

import 'conexion_falsa.dart';

/// Deja que lleguen los datos pendientes de los streams.
Future<void> procesar() => Future<void>.delayed(Duration.zero);

void main() {
  late ConexionFalsa conexion;
  late ChatController chat;

  setUp(() {
    conexion = ConexionFalsa();
    chat = ChatController(nombre: 'ana', conversacion: 'con-general', crearConexion: () => conexion);
  });

  tearDown(() => chat.dispose());

  test('al conectar, lo primero que envía es UNIRSE y queda conectado', () async {
    expect(chat.estado, EstadoConexion.desconectado);
    await chat.conectar();

    expect(chat.estado, EstadoConexion.conectado);
    expect(conexion.enviados.first, contains('"evento":"UNIRSE"'));
    expect(conexion.enviados.first, contains('"usuarioId":"ana"'));
  });

  test('los mensajes recibidos se añaden y avisan a la pantalla, sin duplicados', () async {
    var avisos = 0;
    chat.addListener(() => avisos++);
    await chat.conectar();
    avisos = 0;

    conexion.recibir(unidoJson);
    conexion.recibir(mensajeJson('msg-1', 'luis', 'Hola'));
    conexion.recibir(mensajeJson('msg-1', 'luis', 'Hola')); // repetido (historial + directo)
    conexion.recibir(mensajeJson('msg-2', 'ana', 'Qué tal'));
    await procesar();

    expect(chat.unido, isTrue);
    expect(chat.mensajes.map((m) => m.id), ['msg-1', 'msg-2']);
    expect(chat.esMio(chat.mensajes.last), isTrue);
    expect(avisos, greaterThanOrEqualTo(3));
  });

  test('enviar manda ENVIAR solo si hay texto y conexión', () async {
    expect(chat.enviar('Hola'), isFalse); // aún no está conectado
    await chat.conectar();

    expect(chat.enviar('   '), isFalse);
    expect(chat.enviar('Hola clase'), isTrue);
    expect(conexion.enviados.last, contains('"evento":"ENVIAR"'));
    expect(conexion.enviados.last, contains('"texto":"Hola clase"'));
  });

  test('un ERROR del servidor se avisa una vez por el stream de errores', () async {
    final avisos = <String>[];
    chat.errores.listen(avisos.add);
    await chat.conectar();

    conexion.recibir('{"evento":"ERROR","codigo":"MENSAJE_INVALIDO","mensaje":"Texto demasiado largo"}');
    await procesar();

    expect(avisos, ['Texto demasiado largo']);
  });

  test('si el servidor corta, pasa a desconectado y se puede reconectar', () async {
    await chat.conectar();
    conexion.cortar();
    await procesar();
    expect(chat.estado, EstadoConexion.desconectado);

    conexion = ConexionFalsa(); // la siguiente conexión que pida el controlador
    await chat.conectar();
    expect(chat.estado, EstadoConexion.conectado);
  });

  test('si no se puede conectar, queda desconectado y lo avisa', () async {
    final sinServidor = ChatController(
      nombre: 'ana',
      conversacion: 'con-general',
      crearConexion: () => ConexionFalsa(fallarAlAbrir: true),
    );
    final avisos = <String>[];
    sinServidor.errores.listen(avisos.add);

    await sinServidor.conectar();
    await procesar();

    expect(sinServidor.estado, EstadoConexion.desconectado);
    expect(avisos, hasLength(1));
    sinServidor.dispose();
  });
}
