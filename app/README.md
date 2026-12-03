# App Flutter del chat

Se conecta por WebSocket al servidor Java (`chat/`), que es quien guarda en MongoDB.
La app NUNCA habla con MongoDB directamente: así la contraseña de la base de datos
no va dentro del APK.

## Generar las carpetas de Android (solo la primera vez, desde `app/`)

```bash
flutter create --project-name udit_chat --org es.udit --platforms android .
flutter pub get
```

`flutter create .` no toca los archivos que ya existen (`lib/main.dart`, `pubspec.yaml`, `test/`).

Para el APK de release hace falta el permiso de Internet en
`android/app/src/main/AndroidManifest.xml` (justo dentro de `<manifest ...>`):

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

## Probar y generar el APK

```bash
flutter test
flutter build apk --release --dart-define=SERVIDOR=wss://TU-SERVICIO.onrender.com
```

El APK queda en `build/app/outputs/flutter-apk/app-release.apk`.
La dirección del servidor también se puede cambiar en la pantalla de entrada.
