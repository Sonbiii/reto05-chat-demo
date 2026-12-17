/// Dirección del servidor de chat. Se elige al compilar:
///   flutter build apk --dart-define=SERVIDOR=wss://udit-chat-nolan.onrender.com
/// Si no se indica, se usa el servidor publicado en Render. Para probar con el
/// servidor de tu PC desde el emulador de Android usa ws://10.0.2.2:8080
/// (también se puede cambiar en la pantalla de entrada, en "Servidor").
const String servidorPorDefecto = String.fromEnvironment(
  'SERVIDOR',
  defaultValue: 'wss://udit-chat-nolan.onrender.com',
);

/// Conversación que aparece escrita al abrir la app.
const String conversacionPorDefecto = 'con-general';

/// El mismo límite que valida el servidor (Protocolo.MAX_TEXTO en Java).
const int maxCaracteresMensaje = 1000;
