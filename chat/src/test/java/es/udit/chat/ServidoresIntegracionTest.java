package es.udit.chat;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.OutputStreamWriter;
import java.io.PrintWriter;
import java.net.ServerSocket;
import java.net.Socket;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.WebSocket;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.BlockingQueue;
import java.util.concurrent.CompletionStage;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.TimeUnit;
import org.junit.jupiter.api.Test;

/**
 * Pruebas con los servidores DE VERDAD: se arrancan en un puerto libre y se
 * conectan varios clientes por la red, igual que el navegador, la app o la consola.
 * Demuestran que varios clientes se comunican a la vez (concurrencia real).
 */
class ServidoresIntegracionTest {

    private static final long ESPERA_MS = 5000;

    // ------------------------------------------------------------------
    // Utilidades
    // ------------------------------------------------------------------

    /** Pide al sistema un puerto que no esté en uso. */
    private static int puertoLibre() throws IOException {
        try (ServerSocket s = new ServerSocket(0)) {
            return s.getLocalPort();
        }
    }

    private static JsonObject leer(String json) {
        return JsonParser.parseString(json).getAsJsonObject();
    }

    private static String unirse(String usuario) {
        return "{\"evento\":\"UNIRSE\",\"conversacionId\":\"con-pruebas\",\"usuarioId\":\"" + usuario + "\"}";
    }

    private static String enviar(String texto) {
        return "{\"evento\":\"ENVIAR\",\"conversacionId\":\"con-pruebas\",\"texto\":\"" + texto + "\"}";
    }

    /** Espera el siguiente mensaje con ese evento (salta los demás). */
    private static JsonObject esperarEvento(BlockingQueue<String> cola, String evento) throws InterruptedException {
        long limite = System.currentTimeMillis() + ESPERA_MS;
        while (System.currentTimeMillis() < limite) {
            String json = cola.poll(limite - System.currentTimeMillis(), TimeUnit.MILLISECONDS);
            if (json == null) {
                break;
            }
            JsonObject objeto = leer(json);
            if (evento.equals(objeto.get("evento").getAsString())) {
                return objeto;
            }
        }
        throw new AssertionError("No llegó ningún evento " + evento + " en " + ESPERA_MS + " ms");
    }

    /** Cliente WebSocket mínimo (el que trae Java) que guarda en una cola lo que recibe. */
    private static final class ClienteWs implements WebSocket.Listener {
        final BlockingQueue<String> recibidos = new LinkedBlockingQueue<>();
        private final StringBuilder trozos = new StringBuilder();
        WebSocket conexion;

        static ClienteWs conectar(int puerto) throws Exception {
            ClienteWs cliente = new ClienteWs();
            long limite = System.currentTimeMillis() + ESPERA_MS;
            while (true) {
                try {
                    cliente.conexion = HttpClient.newHttpClient().newWebSocketBuilder()
                            .buildAsync(URI.create("ws://localhost:" + puerto), cliente)
                            .get(ESPERA_MS, TimeUnit.MILLISECONDS);
                    return cliente;
                } catch (Exception e) {
                    // El servidor arranca en otro hilo: puede que aún no esté escuchando.
                    if (System.currentTimeMillis() > limite) {
                        throw e;
                    }
                    Thread.sleep(100);
                }
            }
        }

        void mandar(String json) throws Exception {
            conexion.sendText(json, true).get(ESPERA_MS, TimeUnit.MILLISECONDS);
        }

        void cerrar() throws Exception {
            conexion.sendClose(WebSocket.NORMAL_CLOSURE, "adios").get(ESPERA_MS, TimeUnit.MILLISECONDS);
        }

        @Override
        public CompletionStage<?> onText(WebSocket ws, CharSequence datos, boolean ultimo) {
            trozos.append(datos);
            if (ultimo) {
                recibidos.add(trozos.toString());
                trozos.setLength(0);
            }
            ws.request(1);
            return null;
        }
    }

    // ------------------------------------------------------------------
    // WebSocket
    // ------------------------------------------------------------------

    @Test
    void dosClientesWebSocketSeHablanEnTiempoReal() throws Exception {
        int puerto = puertoLibre();
        ServidorWebSocket servidor = new ServidorWebSocket(puerto, new GestorConversaciones());
        servidor.start();
        try {
            ClienteWs ana = ClienteWs.conectar(puerto);
            ClienteWs luis = ClienteWs.conectar(puerto);
            ana.mandar(unirse("ana"));
            esperarEvento(ana.recibidos, Protocolo.UNIDO);
            luis.mandar(unirse("luis"));
            esperarEvento(luis.recibidos, Protocolo.UNIDO);

            ana.mandar(enviar("Hola Luis"));

            JsonObject paraLuis = esperarEvento(luis.recibidos, Protocolo.MENSAJE).getAsJsonObject("mensaje");
            assertEquals("Hola Luis", paraLuis.get("texto").getAsString());
            assertEquals("ana", paraLuis.get("emisorId").getAsString());
            // Ana también lo recibe: así sabe que el servidor lo ha aceptado.
            esperarEvento(ana.recibidos, Protocolo.MENSAJE);

            // Si Luis se va, Ana puede seguir escribiendo sin errores.
            luis.cerrar();
            ana.mandar(enviar("Sigo aqui"));
            JsonObject propio = esperarEvento(ana.recibidos, Protocolo.MENSAJE).getAsJsonObject("mensaje");
            assertEquals("Sigo aqui", propio.get("texto").getAsString());
            ana.cerrar();
        } finally {
            servidor.stop(1000);
        }
    }

    @Test
    void variosClientesEscribiendoALaVezNoPierdenNiRepitenMensajes() throws Exception {
        final int escritores = 5;
        final int mensajesPorEscritor = 20;
        int puerto = puertoLibre();
        ServidorWebSocket servidor = new ServidorWebSocket(puerto, new GestorConversaciones());
        servidor.start();
        try {
            ClienteWs oyente = ClienteWs.conectar(puerto);
            oyente.mandar(unirse("oyente"));
            esperarEvento(oyente.recibidos, Protocolo.UNIDO);

            List<ClienteWs> clientes = new ArrayList<>();
            for (int i = 0; i < escritores; i++) {
                ClienteWs c = ClienteWs.conectar(puerto);
                c.mandar(unirse("escritor" + i));
                esperarEvento(c.recibidos, Protocolo.UNIDO);
                clientes.add(c);
            }

            // Todos los escritores empiezan A LA VEZ, cada uno en su hilo.
            CountDownLatch salida = new CountDownLatch(1);
            List<Thread> hilos = new ArrayList<>();
            for (int i = 0; i < escritores; i++) {
                ClienteWs c = clientes.get(i);
                int n = i;
                Thread hilo = new Thread(() -> {
                    try {
                        salida.await();
                        for (int m = 0; m < mensajesPorEscritor; m++) {
                            c.mandar(enviar("e" + n + "-m" + m));
                        }
                    } catch (Exception e) {
                        throw new IllegalStateException(e);
                    }
                });
                hilos.add(hilo);
                hilo.start();
            }
            salida.countDown();
            for (Thread hilo : hilos) {
                hilo.join(ESPERA_MS);
            }

            // El oyente tiene que recibir los 100 mensajes, cada uno con un id distinto.
            Set<String> ids = new HashSet<>();
            Set<String> textos = new HashSet<>();
            for (int i = 0; i < escritores * mensajesPorEscritor; i++) {
                JsonObject m = esperarEvento(oyente.recibidos, Protocolo.MENSAJE).getAsJsonObject("mensaje");
                ids.add(m.get("id").getAsString());
                textos.add(m.get("texto").getAsString());
            }
            assertEquals(escritores * mensajesPorEscritor, ids.size());
            assertEquals(escritores * mensajesPorEscritor, textos.size());
        } finally {
            servidor.stop(1000);
        }
    }

    // ------------------------------------------------------------------
    // TCP
    // ------------------------------------------------------------------

    @Test
    void dosClientesTcpSeHablanCadaUnoEnSuHilo() throws Exception {
        int puerto = puertoLibre();
        ServidorChat servidor = new ServidorChat(puerto, new GestorConversaciones());
        // iniciar() se bloquea en accept(): lo lanzamos en un hilo aparte (daemon,
        // para que no impida que termine la JVM de las pruebas).
        Thread hiloServidor = new Thread(() -> {
            try {
                servidor.iniciar();
            } catch (IOException e) {
                throw new IllegalStateException(e);
            }
        }, "servidor-tcp-pruebas");
        hiloServidor.setDaemon(true);
        hiloServidor.start();

        try (Socket ana = conectarTcp(puerto); Socket luis = conectarTcp(puerto)) {
            PrintWriter salidaAna = escritor(ana);
            PrintWriter salidaLuis = escritor(luis);
            BufferedReader entradaAna = lector(ana);
            BufferedReader entradaLuis = lector(luis);

            salidaAna.println(unirse("ana"));
            assertEquals(Protocolo.UNIDO, leer(entradaAna.readLine()).get("evento").getAsString());
            salidaLuis.println(unirse("luis"));
            assertEquals(Protocolo.UNIDO, leer(entradaLuis.readLine()).get("evento").getAsString());

            salidaAna.println(enviar("Hola por TCP"));
            JsonObject paraLuis = leer(entradaLuis.readLine());
            assertEquals(Protocolo.MENSAJE, paraLuis.get("evento").getAsString());
            assertEquals("Hola por TCP", paraLuis.getAsJsonObject("mensaje").get("texto").getAsString());
            assertTrue(hiloServidor.isAlive());
        }
    }

    private static Socket conectarTcp(int puerto) throws Exception {
        long limite = System.currentTimeMillis() + ESPERA_MS;
        while (true) {
            try {
                Socket socket = new Socket("localhost", puerto);
                socket.setSoTimeout((int) ESPERA_MS); // readLine no se queda colgado para siempre
                return socket;
            } catch (IOException e) {
                if (System.currentTimeMillis() > limite) {
                    throw e;
                }
                Thread.sleep(100);
            }
        }
    }

    private static PrintWriter escritor(Socket socket) throws IOException {
        return new PrintWriter(new OutputStreamWriter(socket.getOutputStream(), StandardCharsets.UTF_8), true);
    }

    private static BufferedReader lector(Socket socket) throws IOException {
        return new BufferedReader(new InputStreamReader(socket.getInputStream(), StandardCharsets.UTF_8));
    }
}
