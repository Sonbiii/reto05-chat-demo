# Servidor de chat (PSP · Reto 05)

Servidor de chat en tiempo real hecho en Java 17: varios clientes se conectan a la vez
por **TCP** o por **WebSocket**, se unen a una conversación y reciben al instante lo que
escriben los demás. Los mensajes se guardan en **MongoDB** y quien entra recibe el historial.

- Servidor publicado: `wss://udit-chat-nolan.onrender.com` (Render, plan gratuito: si lleva
  un rato sin uso tarda unos 30–60 s en despertar).
- Clientes que lo usan: la app Flutter (`../app`), la página web (`../web`),
  `prueba-websocket.html` y `ClienteConsola` (TCP).

## Verificación

```bash
cd chat
mvn test
```

Resultado esperado: **28 pruebas, 0 fallos**. Entre ellas hay pruebas que arrancan los
servidores de verdad en un puerto libre y conectan varios clientes por la red
(`ServidoresIntegracionTest`):

| Prueba | Qué demuestra |
|---|---|
| `dosClientesWebSocketSeHablanEnTiempoReal` | Dos clientes WebSocket: lo que escribe uno le llega al otro; si uno se va, el otro sigue |
| `variosClientesEscribiendoALaVezNoPierdenNiRepitenMensajes` | 5 clientes envían 100 mensajes **a la vez** desde 5 hilos: llegan todos y cada uno con un id distinto |
| `dosClientesTcpSeHablanCadaUnoEnSuHilo` | El servidor TCP atiende a dos clientes, cada uno en su hilo |

## Ejecutar en local

```bash
mvn -q compile dependency:copy-dependencies -DincludeScope=runtime

# Windows (en Linux/Mac cambia ";" por ":")
java -cp "target/classes;target/dependency/*" es.udit.chat.ServidorWebSocket    # WebSocket, puerto 8080
java -cp "target/classes;target/dependency/*" es.udit.chat.ServidorChat         # TCP, puerto 8082
java -cp "target/classes;target/dependency/*" es.udit.chat.ClienteConsola ana   # cliente de terminal (TCP)

python -m http.server 5500   # y abre http://localhost:5500/prueba-websocket.html
```

Para guardar en MongoDB, copia `.env.example` como `.env` (en esta carpeta) y pon tu
`MONGODB_URI`. Sin `.env` el servidor arranca igual, pero «solo en memoria».
El `.env` está en `.gitignore`: **nunca** se sube a Git ni va en el ZIP.

## Protocolo

Cada mensaje es un objeto JSON (una línea en TCP, un mensaje en WebSocket).

| Dirección | Evento | Ejemplo |
|---|---|---|
| Cliente → servidor | `UNIRSE` | `{"evento":"UNIRSE","conversacionId":"con-general","usuarioId":"ana"}` |
| Cliente → servidor | `ENVIAR` | `{"evento":"ENVIAR","conversacionId":"con-general","texto":"Hola"}` |
| Servidor → cliente | `UNIDO` | `{"evento":"UNIDO","conversacionId":"con-general"}` (solo a quien entra) |
| Servidor → todos | `MENSAJE` | `{"evento":"MENSAJE","mensaje":{"id":"msg-…","conversacionId":"…","emisorId":"ana","texto":"Hola","enviadoEn":"2026-12-03T18:24:26Z"}}` |
| Servidor → uno | `ERROR` | `{"evento":"ERROR","codigo":"NO_PARTICIPANTE","mensaje":"…"}` |

- El **servidor** pone el id, la fecha (UTC) y el emisor: el cliente no puede falsificarlos.
- Códigos de error: `FORMATO_INVALIDO`, `MENSAJE_INVALIDO` (texto vacío o de más de 1000
  caracteres), `NO_PARTICIPANTE` (enviar sin haberse unido) y `ERROR_INTERNO`.
- Al hacer `UNIRSE` el servidor responde `UNIDO` y después envía los últimos 50 mensajes
  guardados, con el mismo evento `MENSAJE`.

## Clases

| Clase | Qué hace |
|---|---|
| `ServidorChat` | Transporte TCP: espera clientes con `accept()` y crea un hilo por cliente |
| `ManejadorConexion` | Lee y escribe líneas en el socket de un cliente (su propio hilo) |
| `ServidorWebSocket` | Transporte WebSocket: el mismo chat para navegador, Flutter y Render |
| `SesionCliente` | La lógica del chat para un cliente (UNIRSE, ENVIAR), sin saber nada de la red |
| `GestorConversaciones` | Objeto compartido: quién está en cada conversación, crea, guarda y reparte mensajes |
| `Protocolo` / `ProtocoloException` | Convierte entre JSON y objetos Java, y valida lo que llega |
| `Mensaje` | El mensaje (record inmutable) |
| `CanalCliente` | Interfaz "cómo escribirle a un cliente": así la lógica no depende de TCP o WebSocket |
| `RepositorioMensajes` | Interfaz: guardar mensajes y leer el historial |
| `MemoriaRepositorioMensajes` / `MongoRepositorioMensajes` | Las dos formas de guardarlos |
| `Configuracion` | Lee `MONGODB_URI` del entorno o del `.env`, nunca del código, y la oculta en los logs |

## Hilos y datos compartidos

- **TCP:** el hilo principal solo hace `accept()`. Cada cliente tiene su hilo
  (`cliente-<puerto>`), que se bloquea en `readLine()` sin parar a los demás.
- **WebSocket:** la librería Java-WebSocket usa un hilo selector y unos pocos hilos
  trabajadores que llaman a `onOpen`, `onMessage` y `onClose`.
- En los dos casos, varios hilos usan a la vez el **mismo** `GestorConversaciones`:
  - `ConcurrentHashMap` + `ConcurrentHashMap.newKeySet()` para las conversaciones y sus miembros.
  - `AtomicLong` para que dos hilos nunca generen el mismo id de mensaje.
  - `SesionCliente.enviar` es `synchronized`: dos mensajes no se mezclan en la misma conexión.
  - `MemoriaRepositorioMensajes` protege cada `ArrayList` con `synchronized`.
  - `MongoClient` ya es seguro para varios hilos: hay uno solo para todo el servidor.
- Si un cliente se desconecta de golpe, se le saca de todas las conversaciones y los
  demás siguen sin errores.

## Persistencia (MongoDB)

- Cada mensaje se guarda **antes** de repartirlo, así quien entra después lo ve en el historial.
- Base de datos `udit_chat`, colección `mensajes`, con índice por `conversacionId`.
- El contador de ids empieza en la hora actual en milisegundos: tras reiniciar el servidor,
  los ids nuevos no chocan con los que ya están en Mongo.
- Si Mongo falla al guardar, el chat en directo sigue funcionando. Si falla al leer el
  historial, el cliente recibe `ERROR_INTERNO` y la conexión sigue abierta.
- Sin `MONGODB_URI`, o si no conecta en 30 s, el servidor funciona solo en memoria y lo dice
  en el log (sin mostrar nunca la cadena de conexión).

## Despliegue en Render

- `Dockerfile`: compila con Maven y ejecuta `ServidorWebSocket` con Java 17.
- Render indica el puerto con la variable `PORT`; `MONGODB_URI` y `MONGODB_DB` se configuran
  como variables de entorno en Render, nunca en el código ni en la imagen.

## Reto elegido (básico): evento `UNIDO` y hora de cada mensaje

- `Protocolo.unidoJson` y `SesionCliente` confirman la entrada solo a quien se une, antes
  del historial. Antes, el cliente no sabía si había entrado hasta que alguien escribía.
- Los clientes muestran la hora local de cada mensaje a partir de `enviadoEn`, que pone el
  servidor para que todos vean la misma.
- Pruebas: `ProtocoloTest.elUnidoDelServidorLlevaSuEventoYLaConversacion` y
  `SesionClienteTest.alUnirseLoPrimeroQueLlegaEsUnido`.
