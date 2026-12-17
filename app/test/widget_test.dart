import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:udit_chat/app.dart';
import 'package:udit_chat/pantallas/pantalla_chat.dart';

import 'conexion_falsa.dart';

void main() {
  testWidgets('la pantalla de entrada pide el nombre antes de entrar', (tester) async {
    await tester.pumpWidget(const UditChatApp());

    expect(find.text('Entrar al chat'), findsOneWidget);
    await tester.tap(find.text('Entrar al chat'));
    await tester.pump();

    expect(find.text('Escribe tu nombre para que los demás sepan quién eres'), findsOneWidget);
  });

  testWidgets('el chat muestra lo que llega y envía lo que se escribe', (tester) async {
    final conexion = ConexionFalsa();
    await tester.pumpWidget(MaterialApp(
      home: PantallaChat(
        nombre: 'ana',
        conversacion: 'con-general',
        crearConexion: () => conexion,
      ),
    ));
    await tester.pump(); // termina de conectar (la conexión falsa responde al momento)
    await tester.pump();

    expect(find.text('En línea como ana'), findsOneWidget);
    expect(find.text('Aún no hay mensajes aquí.\nEscribe el primero.'), findsOneWidget);

    // Llega un mensaje de otra persona: se ve su texto y su nombre.
    conexion.recibir(unidoJson);
    conexion.recibir(mensajeJson('msg-1', 'luis', 'Hola Ana'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Hola Ana'), findsOneWidget);
    expect(find.text('luis'), findsOneWidget);

    // Escribimos y pulsamos enviar: sale un ENVIAR por la conexión.
    await tester.enterText(find.byType(TextField), 'Hola Luis');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump();
    expect(conexion.enviados.last, contains('"texto":"Hola Luis"'));
    expect(find.text('Hola Luis'), findsNothing); // la caja de texto se vacía

    // Si se corta la conexión, aparece el botón de reconectar.
    conexion.cortar();
    await tester.pump();
    expect(find.text('Sin conexión'), findsOneWidget);
    expect(find.byTooltip('Reconectar'), findsOneWidget);
  });
}
