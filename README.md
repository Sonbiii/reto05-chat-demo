# UDIT Chat · chat en tiempo real

[![Entrega](https://github.com/Sonbiii/reto05-chat-demo/actions/workflows/entrega.yml/badge.svg?branch=mi-chat)](https://github.com/Sonbiii/reto05-chat-demo/actions/workflows/entrega.yml)

Chat grupal en tiempo real (2.º DAM, UDIT): un **servidor Java** con hilos, sockets y
WebSocket que guarda los mensajes en **MongoDB**, y una **app Flutter** que se conecta a él.

| Qué | Dónde |
|---|---|
| Servidor (WebSocket) | `wss://udit-chat-nolan.onrender.com` |
| App Flutter en el navegador (demo) | https://sonbiii.github.io/reto05-chat-demo/ |
| APK para Android | https://github.com/Sonbiii/reto05-chat-demo/releases/latest/download/udit-chat.apk |
| Cliente web ligero (HTML) | https://udit-chat-web.onrender.com |

El servidor está en el plan gratuito de Render: si lleva un rato sin uso, la primera
conexión tarda unos 30–60 s en despertarlo.

## Estructura

| Carpeta | Contenido | Asignatura |
|---|---|---|
| [`chat/`](chat/) | Servidor Java 17 + Maven: protocolo, TCP, WebSocket, concurrencia, MongoDB, pruebas, Dockerfile para Render | PSP |
| [`app/`](app/) | App Flutter: identificación, conversación, envío y recepción por WebSocket | PMDM |
| [`web/`](web/) | Cliente web de una sola página (publicado en Render) | — |
| [`docs/`](docs/) | Diseño del chat (protocolo, eventos, decisiones) | — |
| `.github/workflows/` | GitHub Actions: `mvn test`, `flutter test`, APK release y demo web | — |

Cada carpeta tiene su README con detalles, cómo ejecutarla y cómo probarla.

## Probarlo en local

```bash
# Servidor (en chat/). Sin .env funciona en memoria; con .env guarda en MongoDB.
cd chat
mvn test
mvn -q compile dependency:copy-dependencies -DincludeScope=runtime
java -cp "target/classes;target/dependency/*" es.udit.chat.ServidorWebSocket

# App (en app/), con el emulador de Android abierto
cd app
flutter test
flutter run --dart-define=SERVIDOR=ws://10.0.2.2:8080
```

## Integración continua

En cada `push` GitHub Actions:
1. compila el servidor y pasa `mvn test`;
2. analiza la app, pasa `flutter test` y genera el APK release;
3. publica la versión web de la app en GitHub Pages.

Al subir una etiqueta `v*` (por ejemplo `v1.1.0`), además publica el APK en *Releases*.

## Seguridad

- La cadena de conexión de MongoDB va en `chat/.env` (en local) o en las variables de
  entorno de Render. Nunca está en el código, ni en Git, ni en el APK.
- La app solo habla con el servidor, nunca con MongoDB.
