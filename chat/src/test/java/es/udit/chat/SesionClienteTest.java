package es.udit.chat;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;
import org.junit.jupiter.api.Test;

/**
 * Prueba la lógica del chat SIN red: en lugar de un socket, cada sesión
 * escribe en una lista. Así comprobamos lo mismo que con dos terminales,
 * pero en milisegundos y sin arrancar el servidor.
 */
class SesionClienteTest {

    private static final String UNIRSE_ANA =
            "{\"evento\":\"UNIRSE\",\"conversacionId\":\"con-general\",\"usuarioId\":\"ana\"}";
    private static final String UNIRSE_LUIS =
            "{\"evento\":\"UNIRSE\",\"conversacionId\":\"con-general\",\"usuarioId\":\"luis\"}";
    private static final String ENVIAR_HOLA =
            "{\"evento\":\"ENVIAR\",\"conversacionId\":\"con-general\",\"texto\":\"Hola\"}";

    /** Convierte una línea JSON recibida en un objeto para poder mirar sus campos. */
    private static JsonObject leer(String json) {
        return JsonParser.parseString(json).getAsJsonObject();
    }

    /** Se queda solo con los eventos MENSAJE de lo recibido. */
    private static List<JsonObject> mensajes(List<String> recibidos) {
        return recibidos.stream()
                .map(SesionClienteTest::leer)
                .filter(j -> Protocolo.MENSAJE.equals(j.get("evento").getAsString()))
                .toList();
    }

    // ------------------------------------------------------------------
    // Paso 6: la lógica funciona igual para TCP y para WebSocket
    // ------------------------------------------------------------------

    @Test
    void loQueEscribeUnoLoRecibenTodosLosUnidosConSuEmisor() {
        GestorConversaciones gestor = new GestorConversaciones();
        List<String> paraAna = new CopyOnWriteArrayList<>();
        List<String> paraLuis = new CopyOnWriteArrayList<>();
        SesionCliente ana = new SesionCliente(gestor, paraAna::add);
        SesionCliente luis = new SesionCliente(gestor, paraLuis::add);

        ana.procesar(UNIRSE_ANA);
        luis.procesar(UNIRSE_LUIS);
        ana.procesar(ENVIAR_HOLA);

        List<JsonObject> recibidosPorLuis = mensajes(paraLuis);
        assertEquals(1, recibidosPorLuis.size());
        JsonObject mensaje = recibidosPorLuis.get(0).getAsJsonObject("mensaje");
        assertEquals("Hola", mensaje.get("texto").getAsString());
        // El emisor lo pone el servidor a partir de quién se unió.
        assertEquals("ana", mensaje.get("emisorId").getAsString());
        // Ana también recibe su propio mensaje (así sabe que ha llegado).
        assertEquals(1, mensajes(paraAna).size());
    }

    @Test
    void enviarSinUnirseDaNoParticipante() {
        GestorConversaciones gestor = new GestorConversaciones();
        List<String> recibidos = new CopyOnWriteArrayList<>();
        SesionCliente ana = new SesionCliente(gestor, recibidos::add);

        ana.procesar(ENVIAR_HOLA); // sin UNIRSE antes

        assertEquals(1, recibidos.size());
        JsonObject error = leer(recibidos.get(0));
        assertEquals(Protocolo.ERROR, error.get("evento").getAsString());
        assertEquals(Protocolo.NO_PARTICIPANTE, error.get("codigo").getAsString());
    }

    @Test
    void unEventoDesconocidoDaFormatoInvalido() {
        GestorConversaciones gestor = new GestorConversaciones();
        List<String> recibidos = new CopyOnWriteArrayList<>();
        SesionCliente ana = new SesionCliente(gestor, recibidos::add);

        ana.procesar("{\"evento\":\"BAILAR\"}");

        assertEquals(1, recibidos.size());
        assertEquals(Protocolo.FORMATO_INVALIDO, leer(recibidos.get(0)).get("codigo").getAsString());
    }

    // ------------------------------------------------------------------
    // Paso 7: quien entra recibe el historial
    // ------------------------------------------------------------------

    @Test
    void quienEntraDespuesRecibeElHistorialEnOrden() {
        GestorConversaciones gestor = new GestorConversaciones();
        SesionCliente ana = new SesionCliente(gestor, json -> { });
        ana.procesar(UNIRSE_ANA);
        ana.procesar("{\"evento\":\"ENVIAR\",\"conversacionId\":\"con-general\",\"texto\":\"primero\"}");
        ana.procesar("{\"evento\":\"ENVIAR\",\"conversacionId\":\"con-general\",\"texto\":\"segundo\"}");

        // Luis entra DESPUÉS de que Ana haya escrito.
        List<String> paraLuis = new CopyOnWriteArrayList<>();
        SesionCliente luis = new SesionCliente(gestor, paraLuis::add);
        luis.procesar(UNIRSE_LUIS);

        List<JsonObject> historial = mensajes(paraLuis);
        assertEquals(2, historial.size());
        assertEquals("primero", historial.get(0).getAsJsonObject("mensaje").get("texto").getAsString());
        assertEquals("segundo", historial.get(1).getAsJsonObject("mensaje").get("texto").getAsString());
    }

    @Test
    void siLaBaseDeDatosFallaElClienteRecibeErrorInterno() {
        // Repositorio "roto": guarda sin problema pero falla al leer el historial.
        RepositorioMensajes roto = new RepositorioMensajes() {
            @Override
            public void guardar(Mensaje mensaje) { }

            @Override
            public List<Mensaje> historial(String conversacionId) {
                throw new IllegalStateException("Mongo no responde");
            }
        };
        List<String> recibidos = new CopyOnWriteArrayList<>();
        SesionCliente ana = new SesionCliente(new GestorConversaciones(roto), recibidos::add);

        ana.procesar(UNIRSE_ANA);

        JsonObject ultimo = leer(recibidos.get(recibidos.size() - 1));
        assertEquals(Protocolo.ERROR_INTERNO, ultimo.get("codigo").getAsString());
    }

    // ------------------------------------------------------------------
    // Reto básico: evento UNIDO
    // ------------------------------------------------------------------

    @Test
    void alUnirseLoPrimeroQueLlegaEsUnido() {
        GestorConversaciones gestor = new GestorConversaciones();
        List<String> recibidos = new CopyOnWriteArrayList<>();
        SesionCliente ana = new SesionCliente(gestor, recibidos::add);

        ana.procesar(UNIRSE_ANA);

        assertTrue(recibidos.size() >= 1);
        JsonObject unido = leer(recibidos.get(0));
        assertEquals(Protocolo.UNIDO, unido.get("evento").getAsString());
        assertEquals("con-general", unido.get("conversacionId").getAsString());
    }
}
