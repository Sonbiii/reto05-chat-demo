package es.udit.chat;

import java.net.InetSocketAddress;
import org.java_websocket.WebSocket;
import org.java_websocket.handshake.ClientHandshake;
import org.java_websocket.server.WebSocketServer;

/**
 * Transporte WebSocket: el MISMO chat que ServidorChat, pero por WebSocket,
 * que es lo que entienden el navegador, la app Flutter y la nube (Render).
 *
 * El protocolo no cambia: cada mensaje WebSocket es un JSON del protocolo.
 * Toda la lógica sigue en SesionCliente; esta clase solo conecta la red con ella.
 *
 * Diferencia con TCP: aquí NO creamos un hilo por cliente. La librería
 * Java-WebSocket usa un hilo que vigila todas las conexiones y unos pocos
 * hilos "trabajadores" que llaman a onOpen, onMessage, onClose... Por eso el
 * gestor sigue necesitando estructuras seguras para varios hilos.
 */
public class ServidorWebSocket extends WebSocketServer {

    private final GestorConversaciones gestor;

    public ServidorWebSocket(int puerto, GestorConversaciones gestor) {
        // InetSocketAddress(puerto) escucha en todas las interfaces (0.0.0.0),
        // que es lo que necesita Render para recibir conexiones de fuera.
        super(new InetSocketAddress(puerto));
        this.gestor = gestor;
        // Permite reiniciar el servidor enseguida sin "Address already in use".
        setReuseAddr(true);
    }

    /** Se ha conectado un cliente nuevo: le creamos su sesión. */
    @Override
    public void onOpen(WebSocket conexion, ClientHandshake saludo) {
        // "conexion::send" = "para escribirle a este cliente, usa conexion.send".
        SesionCliente sesion = new SesionCliente(gestor, conexion::send);
        // Guardamos la sesión DENTRO de la conexión para encontrarla después.
        conexion.setAttachment(sesion);
        System.out.println("[" + Thread.currentThread().getName() + "] cliente WebSocket conectado");
    }

    /** Ha llegado un mensaje de texto: se lo pasamos a la sesión de ese cliente. */
    @Override
    public void onMessage(WebSocket conexion, String mensaje) {
        SesionCliente sesion = conexion.getAttachment();
        sesion.procesar(mensaje);
    }

    /** El cliente se ha ido: lo sacamos de todas las conversaciones. */
    @Override
    public void onClose(WebSocket conexion, int codigo, String motivo, boolean remoto) {
        SesionCliente sesion = conexion.getAttachment();
        if (sesion != null) {
            gestor.salirDeTodas(sesion);
        }
        System.out.println("[" + Thread.currentThread().getName() + "] cliente WebSocket desconectado");
    }

    @Override
    public void onError(WebSocket conexion, Exception e) {
        if (conexion == null) {
            // Error del propio servidor (por ejemplo, el puerto ya está en uso).
            System.err.println("Error del servidor WebSocket: " + e.getMessage());
        } else {
            // Error en una conexión concreta: los demás clientes siguen igual.
            System.err.println("Error en una conexión WebSocket: " + e.getMessage());
        }
    }

    @Override
    public void onStart() {
        System.out.println("Servidor WebSocket escuchando en el puerto " + getPort());
    }

    public static void main(String[] args) {
        // En la nube (Render) el puerto lo decide la plataforma con la variable PORT.
        // En local usamos 8080, o el que se pase como argumento.
        int puerto = 8080;
        String puertoEntorno = System.getenv("PORT");
        if (args.length > 0) {
            puerto = Integer.parseInt(args[0]);
        } else if (puertoEntorno != null && !puertoEntorno.isBlank()) {
            puerto = Integer.parseInt(puertoEntorno.trim());
        }

        GestorConversaciones gestor = new GestorConversaciones(Configuracion.crearRepositorio());
        // start() arranca el servidor en su propio hilo y vuelve enseguida.
        new ServidorWebSocket(puerto, gestor).start();
    }
}
