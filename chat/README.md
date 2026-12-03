# Servidor de chat (Java)

Chat grupal en tiempo real: un servidor Java con hilos, por TCP y por WebSocket,
que guarda los mensajes en MongoDB y envía el historial al entrar.

## Cómo se ejecuta (desde esta carpeta `chat/`)

```bash
mvn test                                                    # todas las pruebas en verde
mvn -q compile dependency:copy-dependencies -DincludeScope=runtime

# Windows (en Linux/Mac cambia ";" por ":")
java -cp "target/classes;target/dependency/*" es.udit.chat.ServidorChat         # TCP, puerto 8082
java -cp "target/classes;target/dependency/*" es.udit.chat.ClienteConsola ana   # cliente de terminal
java -cp "target/classes;target/dependency/*" es.udit.chat.ServidorWebSocket    # WebSocket, puerto 8080

python -m http.server 5500   # y abre http://localhost:5500/prueba-websocket.html
```

Para guardar en MongoDB, copia `.env.example` como `.env` (en esta carpeta) y pon tu
`MONGODB_URI`. Sin `.env` el servidor arranca igual, pero «solo en memoria».

## Clases

| Clase | Qué hace |
|---|---|
| `ServidorChat` | Transporte TCP: espera clientes con `accept()` y crea un hilo por cliente |
| `ManejadorConexion` | Lee y escribe líneas en el socket de un cliente (su propio hilo) |
| `ServidorWebSocket` | Transporte WebSocket: el mismo chat para navegador, Flutter y Render |
| `SesionCliente` | La lógica del chat para un cliente (UNIRSE, ENVIAR), sin saber nada de la red |
| `GestorConversaciones` | Objeto compartido: quién está en cada conversación, crea y reparte mensajes |
| `Protocolo` | Convierte entre JSON y objetos Java, y valida lo que llega |
| `RepositorioMensajes` | Interfaz: guardar mensajes y leer el historial |
| `MemoriaRepositorioMensajes` / `MongoRepositorioMensajes` | Las dos formas de guardarlos |
| `Configuracion` | Lee `MONGODB_URI` del entorno o del `.env`, nunca del código |

## Hilos y datos compartidos

- **TCP:** el hilo principal solo hace `accept()`. Cada cliente tiene su hilo
  (`cliente-<puerto>`), que se bloquea en `readLine()` sin parar a los demás.
- **WebSocket:** la librería usa un hilo selector y unos pocos hilos trabajadores
  (`WebSocketWorker-N`) que llaman a `onOpen`, `onMessage` y `onClose`.
- En los dos casos, varios hilos usan a la vez el **mismo** `GestorConversaciones`:
  - `ConcurrentHashMap` + `ConcurrentHashMap.newKeySet()` para las conversaciones y sus unidos.
  - `AtomicLong` para que dos hilos nunca generen el mismo id de mensaje.
  - `SesionCliente.enviar` es `synchronized`: dos mensajes no se mezclan en la misma conexión.
  - `MemoriaRepositorioMensajes` protege cada `ArrayList` con `synchronized`.
  - `MongoClient` ya es seguro para varios hilos: hay uno solo para todo el servidor.

## Paso 7: MongoDB

- Cada mensaje se guarda **antes** de repartirlo, así quien entra después lo ve en el historial.
- Al hacer `UNIRSE`, el servidor envía los últimos 50 mensajes con el evento `MENSAJE` de siempre.
- El contador de ids empieza en la hora actual en milisegundos: tras reiniciar, los ids nuevos
  no chocan con los que ya están guardados en Mongo.
- Si Mongo falla al guardar, el chat en directo sigue funcionando. Si falla al leer el historial,
  el cliente recibe `ERROR_INTERNO` y la conexión sigue abierta.

## Reto elegido (básico): evento `UNIDO` y hora de cada mensaje

**Qué he cambiado**

- `Protocolo`: constante `UNIDO` y método `unidoJson(conversacionId)`.
- `SesionCliente`: tras unirse, envía `{"evento":"UNIDO","conversacionId":"..."}` **solo a quien
  se ha unido**, y después el historial.
- `prueba-websocket.html`: muestra «Has entrado en ...» al recibir `UNIDO` y la hora local de
  cada mensaje (a partir de `enviadoEn`, que el servidor guarda en UTC).

**Por qué**

- Sin `UNIDO`, el cliente no sabe si la entrada ha ido bien: no recibe nada hasta que alguien
  escribe. El diseño (`docs/diseno-chat.md`, apartado 4.2) ya incluía este evento.
- La hora la pone el servidor, no el móvil, para que todos vean la misma.

**Cómo se prueba**

- `ProtocoloTest.elUnidoDelServidorLlevaSuEventoYLaConversacion`
- `SesionClienteTest.alUnirseLoPrimeroQueLlegaEsUnido`
