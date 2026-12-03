import 'package:flutter_test/flutter_test.dart';
import 'package:udit_chat/main.dart';

void main() {
  testWidgets('La pantalla de entrada muestra el botón Entrar', (tester) async {
    await tester.pumpWidget(const UditChatApp());
    expect(find.text('Entrar'), findsOneWidget);
  });

  test('La hora del mensaje se calcula a partir de la fecha del servidor', () {
    const mensaje = Mensaje(
      id: 'msg-1',
      conversacionId: 'con-general',
      emisorId: 'ana',
      texto: 'Hola',
      enviadoEn: '2026-12-03T18:24:26.597851429Z',
    );
    expect(mensaje.hora, matches(RegExp(r'^\d\d:\d\d$')));
  });
}
