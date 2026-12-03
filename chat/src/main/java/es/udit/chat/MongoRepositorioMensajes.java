package es.udit.chat;

import com.mongodb.ConnectionString;
import com.mongodb.MongoClientSettings;
import com.mongodb.client.MongoClient;
import com.mongodb.client.MongoClients;
import com.mongodb.client.MongoCollection;
import com.mongodb.client.model.Filters;
import com.mongodb.client.model.Indexes;
import com.mongodb.client.model.Sorts;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.concurrent.TimeUnit;
import org.bson.Document;

/**
 * Guarda los mensajes en MongoDB, en la colección "mensajes".
 * Cada mensaje es un documento con los mismos campos que el record Mensaje:
 * { id, conversacionId, emisorId, texto, enviadoEn }
 *
 * MongoClient es seguro para varios hilos y mantiene él solo un grupo de
 * conexiones, así que basta con UNO para todo el servidor.
 */
public class MongoRepositorioMensajes implements RepositorioMensajes {

    private final MongoClient cliente;
    private final MongoCollection<Document> coleccion;

    /**
     * Conecta con MongoDB. La cadena de conexión llega de fuera (variable de
     * entorno o .env): nunca se escribe en el código.
     * Lanza una excepción si no puede conectar, para avisar al arrancar.
     */
    public MongoRepositorioMensajes(String uri, String nombreBaseDatos) {
        MongoClientSettings ajustes = MongoClientSettings.builder()
                .applyConnectionString(new ConnectionString(uri))
                // Hasta 30 s para encontrar el servidor: en la nube (Render) la primera
                // conexión cifrada con Atlas puede tardar bastante al arrancar en frío.
                .applyToClusterSettings(c -> c.serverSelectionTimeout(30, TimeUnit.SECONDS))
                .build();
        this.cliente = MongoClients.create(ajustes);
        try {
            this.coleccion = cliente.getDatabase(nombreBaseDatos).getCollection("mensajes");
            // "ping" comprueba YA que la conexión y la contraseña funcionan.
            cliente.getDatabase(nombreBaseDatos).runCommand(new Document("ping", 1));
            // Índice por conversación: leer el historial no tiene que recorrer toda la colección.
            coleccion.createIndex(Indexes.ascending("conversacionId"));
        } catch (RuntimeException e) {
            cliente.close(); // no dejamos conexiones abiertas si algo falla
            throw e;
        }
    }

    @Override
    public void guardar(Mensaje mensaje) {
        Document documento = new Document("id", mensaje.id())
                .append("conversacionId", mensaje.conversacionId())
                .append("emisorId", mensaje.emisorId())
                .append("texto", mensaje.texto())
                .append("enviadoEn", mensaje.enviadoEn());
        coleccion.insertOne(documento);
    }

    @Override
    public List<Mensaje> historial(String conversacionId) {
        List<Mensaje> resultado = new ArrayList<>();
        // Pedimos los MÁS NUEVOS primero (_id de Mongo crece con el tiempo)
        // y nos quedamos con MAX_HISTORIAL...
        for (Document d : coleccion.find(Filters.eq("conversacionId", conversacionId))
                .sort(Sorts.descending("_id"))
                .limit(MAX_HISTORIAL)) {
            resultado.add(new Mensaje(
                    d.getString("id"),
                    d.getString("conversacionId"),
                    d.getString("emisorId"),
                    d.getString("texto"),
                    d.getString("enviadoEn")));
        }
        // ...y les damos la vuelta para que queden del más antiguo al más nuevo.
        Collections.reverse(resultado);
        return resultado;
    }
}
