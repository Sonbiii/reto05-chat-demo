package es.udit.chat;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;
import org.junit.jupiter.api.Test;

/** Comprueba el repositorio en memoria, que es el que se usa sin MongoDB. */
class MemoriaRepositorioMensajesTest {

    private static Mensaje mensaje(String id, String conversacionId) {
        return new Mensaje(id, conversacionId, "ana", "texto " + id, "2026-12-03T10:00:00Z");
    }

    @Test
    void cadaConversacionTieneSuPropioHistorial() {
        RepositorioMensajes repositorio = new MemoriaRepositorioMensajes();
        repositorio.guardar(mensaje("msg-1", "con-general"));
        repositorio.guardar(mensaje("msg-2", "con-otra"));

        assertEquals(1, repositorio.historial("con-general").size());
        assertEquals("msg-1", repositorio.historial("con-general").get(0).id());
        assertTrue(repositorio.historial("con-vacia").isEmpty());
    }

    @Test
    void elHistorialDevuelveSoloLosUltimosEnOrden() {
        RepositorioMensajes repositorio = new MemoriaRepositorioMensajes();
        int total = RepositorioMensajes.MAX_HISTORIAL + 10;
        for (int i = 1; i <= total; i++) {
            repositorio.guardar(mensaje("msg-" + i, "con-general"));
        }

        List<Mensaje> historial = repositorio.historial("con-general");

        assertEquals(RepositorioMensajes.MAX_HISTORIAL, historial.size());
        assertEquals("msg-11", historial.get(0).id());                 // el más antiguo que queda
        assertEquals("msg-" + total, historial.get(historial.size() - 1).id()); // el último
    }
}
