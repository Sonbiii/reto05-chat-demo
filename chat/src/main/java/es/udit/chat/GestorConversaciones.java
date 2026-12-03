package es.udit.chat;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;

/**
 * Guarda quién está en cada conversación y reparte los mensajes.
 *
 * ES UN OBJETO COMPARTIDO: lo usan a la vez todos los hilos del servidor
 * (uno por cliente). Por eso usa estructuras seguras para varios hilos.
 */
public class GestorConversaciones {

    // conversacionId -> conjunto de clientes unidos a ella.
    // ConcurrentHashMap permite que varios hilos lean y modifiquen el mapa
    // a la vez sin corromperlo (con un HashMap normal NO sería seguro).
    private final Map<String, Set<CanalCliente>> conversaciones = new ConcurrentHashMap<>();

    // Contador para los id de los mensajes. AtomicLong garantiza que dos
    // hilos nunca obtienen el mismo número, sin necesidad de bloquear nada.
    // Empieza en la hora actual (en milisegundos) y no en 0: así, al reiniciar
    // el servidor, los id nuevos no repiten los que ya están guardados en MongoDB.
    private final AtomicLong contadorMensajes = new AtomicLong(System.currentTimeMillis());

    // Dónde se guardan los mensajes (memoria o MongoDB).
    private final RepositorioMensajes repositorio;

    /** Gestor que guarda los mensajes solo en memoria (lo usan las pruebas). */
    public GestorConversaciones() {
        this(new MemoriaRepositorioMensajes());
    }

    /** Gestor que guarda los mensajes en el repositorio indicado (por ejemplo, MongoDB). */
    public GestorConversaciones(RepositorioMensajes repositorio) {
        this.repositorio = repositorio;
    }

    /** Añade un cliente a una conversación (la crea si no existía). */
    public void unir(String conversacionId, CanalCliente canal) {
        conversaciones
                // computeIfAbsent es atómico: si dos hilos crean la misma
                // conversación a la vez, solo se crea un conjunto.
                .computeIfAbsent(conversacionId, id -> ConcurrentHashMap.newKeySet())
                .add(canal);
    }

    /** Saca a un cliente de una conversación. */
    public void salir(String conversacionId, CanalCliente canal) {
        Set<CanalCliente> unidos = conversaciones.get(conversacionId);
        if (unidos != null) {
            unidos.remove(canal);
        }
    }

    /** Saca a un cliente de TODAS las conversaciones (cuando se desconecta). */
    public void salirDeTodas(CanalCliente canal) {
        for (Set<CanalCliente> unidos : conversaciones.values()) {
            unidos.remove(canal);
        }
    }

    /** Últimos mensajes guardados de una conversación (para enviarlos al entrar). */
    public List<Mensaje> historial(String conversacionId) {
        return repositorio.historial(conversacionId);
    }

    /** ¿Está este cliente en la conversación? Sirve para el error NO_PARTICIPANTE. */
    public boolean estaUnido(String conversacionId, CanalCliente canal) {
        Set<CanalCliente> unidos = conversaciones.get(conversacionId);
        return unidos != null && unidos.contains(canal);
    }

    /**
     * Crea el mensaje y lo reparte a todos los unidos a la conversación.
     * El SERVIDOR pone el id y la fecha, no el cliente (ver docs/diseno-chat.md).
     * Devuelve el mensaje creado.
     *
     * LIMITACIÓN CONOCIDA: si dos hilos publican a la vez, dos clientes
     * podrían recibir los mensajes en distinto orden. Es un buen reto de
     * clase: ¿cómo se arregla? (pista: la palabra clave synchronized).
     */
    public Mensaje publicar(String conversacionId, String emisorId, String texto) {
        long numero = contadorMensajes.incrementAndGet();
        Mensaje mensaje = new Mensaje(
                "msg-" + numero, // msg-1796321403246, msg-1796321403247...
                conversacionId,
                emisorId,
                texto,
                Instant.now().toString()); // fecha UTC en formato ISO 8601

        // Primero lo guardamos, para que quien entre después lo vea en el historial.
        try {
            repositorio.guardar(mensaje);
        } catch (RuntimeException e) {
            // Si la base de datos falla, el chat en directo sigue funcionando.
            System.err.println("No se pudo guardar el mensaje " + mensaje.id() + ": "
                    + e.getClass().getSimpleName());
        }

        // Convertimos a JSON UNA sola vez y se lo mandamos a todos.
        String json = Protocolo.mensajeJson(mensaje);

        Set<CanalCliente> unidos = conversaciones.get(conversacionId);
        if (unidos != null) {
            // Recorrer un conjunto concurrente es seguro aunque otro hilo
            // entre o salga mientras tanto.
            for (CanalCliente canal : unidos) {
                try {
                    canal.enviar(json);
                } catch (RuntimeException e) {
                    // Si un cliente falla, los demás deben recibirlo igual.
                    System.err.println("No se pudo enviar a un cliente: " + e.getMessage());
                }
            }
        }
        return mensaje;
    }
}