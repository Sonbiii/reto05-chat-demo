# App Flutter del chat (PMDM)

App móvil del chat UDIT: el usuario se identifica, entra en una conversación y envía y
recibe mensajes en tiempo real. Se conecta por **WebSocket** al servidor Java (`../chat`),
publicado en `wss://udit-chat-nolan.onrender.com`, que es quien guarda en MongoDB.
La app nunca habla con MongoDB directamente: así ninguna contraseña va dentro del APK.

## Funcionalidad

- **Entrada:** nombre (obligatorio), conversación y, desplegando "Servidor", la dirección
  del servidor (por defecto, el de Render).
- **Chat:**
  - al entrar llega el historial guardado y después los mensajes nuevos al instante;
  - mis mensajes a la derecha, en amarillo; los de los demás a la izquierda, con avatar
    e inicial;
  - los mensajes seguidos de una misma persona se agrupan;
  - separadores "Hoy", "Ayer" o la fecha, y la hora local en cada mensaje;
  - en la cabecera, un punto de color con el estado (conectando, en línea, sin conexión)
    y un botón para reconectar;
  - los errores del servidor (por ejemplo, un texto demasiado largo) salen en un aviso
    abajo;
  - volver atrás cierra la conexión.

## Organización del código

```
lib/
├── main.dart                     arranque
├── app.dart                      MaterialApp, tema y colores
├── config.dart                   servidor por defecto (--dart-define=SERVIDOR=...)
├── modelos/mensaje.dart          el Mensaje (igual que en el servidor Java)
├── servicios/
│   ├── protocolo.dart            JSON <-> eventos (UNIRSE, ENVIAR, MENSAJE, UNIDO, ERROR)
│   └── conexion_chat.dart        interfaz ConexionChat + ConexionWebSocket (web_socket_channel)
├── estado/
│   ├── chat_controller.dart      estado y lógica del chat (ChangeNotifier)
│   └── elementos_lista.dart      separadores de día y grupos (función pura)
├── pantallas/
│   ├── pantalla_entrada.dart     formulario con validación
│   └── pantalla_chat.dart        la conversación
└── widgets/                      burbuja, avatar, indicador de estado, fondo de cuaderno
```

**Gestión de estado:**
- `ChatController` (`ChangeNotifier`) guarda los mensajes, el estado de la conexión y si
  el servidor ha confirmado la entrada.
- Cuando algo cambia llama a `notifyListeners()`, y la pantalla se repinta sola con
  `ListenableBuilder`.
- La pantalla no toca el WebSocket: solo llama a `conectar()` y `enviar()`.

**Conexión intercambiable:**
- El controlador recibe una `ConexionChat`. En la app es `ConexionWebSocket`; en las
  pruebas, `ConexionFalsa`, así que el chat se prueba sin red ni servidor.

## Pruebas

```bash
flutter test
```

- `protocolo_test.dart`: el JSON que se envía y cómo se leen los eventos del servidor,
  incluidos los datos inválidos.
- `chat_controller_test.dart`:
  - UNIRSE es lo primero que se envía;
  - los mensajes llegan sin duplicados;
  - se envía solo con texto y conexión;
  - los errores se avisan;
  - corte de conexión, reconexión y fallo al conectar.
- `elementos_lista_test.dart`: separadores "Hoy" y "Ayer", y agrupación de mensajes.
- `widget_test.dart`:
  - validación de la entrada;
  - en el chat: recibir, enviar y ver el aviso de sin conexión.

## Ejecutar y generar el APK

```bash
flutter pub get
flutter run                                   # emulador o móvil conectado
flutter build apk --release                   # usa el servidor de Render por defecto
flutter build apk --release --dart-define=SERVIDOR=ws://10.0.2.2:8080   # servidor de tu PC (emulador)
```

El APK queda en `build/app/outputs/flutter-apk/app-release.apk`.
GitHub Actions lo genera también en cada versión (`v*`) y lo publica en *Releases*
(ver el README de la raíz del repositorio).

Si Android dice "Aplicación no instalada", desinstala antes cualquier versión anterior de
"UDIT Chat": un APK firmado con otra clave no puede instalarse encima.
