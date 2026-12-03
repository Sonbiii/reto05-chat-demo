package es.udit.chat;

import java.util.List;

/**
 * Dónde se guardan los mensajes. Es una interfaz, igual que CanalCliente:
 * el gestor sabe QUÉ puede hacer (guardar y leer el historial), pero no CÓMO.
 *
 * Hay dos implementaciones:
 * - MemoriaRepositorioMensajes: en una lista (se pierde al reiniciar). Para pruebas
 *   y para cuando no hay base de datos configurada.
 * - MongoRepositorioMensajes: en MongoDB (sigue ahí tras reiniciar el servidor).
 */
public interface RepositorioMensajes {

    /** Cuántos mensajes del historial se envían como máximo al entrar. */
    int MAX_HISTORIAL = 50;

    /** Guarda un mensaje ya creado por el servidor (con id y fecha). */
    void guardar(Mensaje mensaje);

    /** Últimos mensajes de una conversación, del más antiguo al más nuevo. */
    List<Mensaje> historial(String conversacionId);
}
