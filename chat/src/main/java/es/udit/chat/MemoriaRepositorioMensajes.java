package es.udit.chat;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Guarda los mensajes en memoria. Se pierden al reiniciar el servidor.
 * Se usa en las pruebas y cuando no hay MONGODB_URI ("solo en memoria").
 */
public class MemoriaRepositorioMensajes implements RepositorioMensajes {

    // conversacionId -> lista de sus mensajes, en orden de llegada.
    private final Map<String, List<Mensaje>> mensajes = new ConcurrentHashMap<>();

    @Override
    public void guardar(Mensaje mensaje) {
        List<Mensaje> lista = mensajes.computeIfAbsent(
                mensaje.conversacionId(), id -> new ArrayList<>());
        // ArrayList NO es segura para varios hilos: usamos la propia lista
        // como cerrojo, y así dos hilos no la modifican a la vez.
        synchronized (lista) {
            lista.add(mensaje);
        }
    }

    @Override
    public List<Mensaje> historial(String conversacionId) {
        List<Mensaje> lista = mensajes.get(conversacionId);
        if (lista == null) {
            return List.of();
        }
        synchronized (lista) {
            int desde = Math.max(0, lista.size() - MAX_HISTORIAL);
            // Devolvemos una COPIA: quien la recorra no choca con otro hilo que añade.
            return new ArrayList<>(lista.subList(desde, lista.size()));
        }
    }
}
