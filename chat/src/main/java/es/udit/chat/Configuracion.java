package es.udit.chat;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

/**
 * Lee la configuración que NO puede ir en el código (la clave de la base de datos).
 *
 * Busca cada valor en este orden:
 * 1. Variables de entorno del sistema (así funciona en Render).
 * 2. El archivo .env de la carpeta desde la que se ejecuta Java (en local: chat/.env).
 *
 * El .env está en .gitignore: nunca se sube a Git.
 */
public final class Configuracion {

    private Configuracion() {
        // Solo métodos estáticos.
    }

    /** Devuelve el valor de una clave, o null si no está en ningún sitio. */
    public static String leer(String clave) {
        String valor = System.getenv(clave);
        if (valor != null && !valor.isBlank()) {
            return valor.trim();
        }
        return leerDeArchivo(Path.of(".env"), clave);
    }

    /**
     * Busca "CLAVE=valor" en un archivo .env. Ignora líneas vacías y
     * comentarios (#), y quita comillas alrededor del valor si las hay.
     */
    static String leerDeArchivo(Path archivo, String clave) {
        if (!Files.exists(archivo)) {
            return null;
        }
        try {
            List<String> lineas = Files.readAllLines(archivo, StandardCharsets.UTF_8);
            for (String linea : lineas) {
                String limpia = linea.trim();
                if (limpia.isEmpty() || limpia.startsWith("#") || !limpia.contains("=")) {
                    continue;
                }
                // Cortamos en el PRIMER "=": la URI de Mongo puede llevar más "=" dentro.
                int igual = limpia.indexOf('=');
                String nombre = limpia.substring(0, igual).trim();
                String valor = limpia.substring(igual + 1).trim();
                if (valor.length() >= 2
                        && (valor.startsWith("\"") && valor.endsWith("\"")
                        || valor.startsWith("'") && valor.endsWith("'"))) {
                    valor = valor.substring(1, valor.length() - 1);
                }
                if (nombre.equals(clave) && !valor.isBlank()) {
                    return valor;
                }
            }
        } catch (IOException e) {
            System.err.println("No se pudo leer " + archivo + ": " + e.getMessage());
        }
        return null;
    }

    /**
     * Quita del texto cualquier cadena de conexión (mongodb://... o mongodb+srv://...)
     * para que la contraseña nunca acabe en los logs.
     */
    static String sinSecretos(String texto) {
        if (texto == null) {
            return "(sin detalle)";
        }
        return texto.replaceAll("mongodb(\\+srv)?://\\S+", "<cadena de conexión oculta>");
    }

    /**
     * Elige dónde guardar los mensajes: MongoDB si hay MONGODB_URI y conecta;
     * si no, en memoria (el chat funciona igual, pero sin historial tras reiniciar).
     * Nunca se imprime la URI: lleva la contraseña.
     */
    public static RepositorioMensajes crearRepositorio() {
        String uri = leer("MONGODB_URI");
        if (uri == null) {
            System.out.println("No se encuentra MONGODB_URI: el servidor funciona solo en memoria");
            return new MemoriaRepositorioMensajes();
        }
        String baseDatos = leer("MONGODB_DB");
        if (baseDatos == null) {
            baseDatos = "udit_chat";
        }
        try {
            RepositorioMensajes mongo = new MongoRepositorioMensajes(uri, baseDatos);
            System.out.println("Mensajes guardados en MongoDB (base de datos " + baseDatos + ")");
            return mongo;
        } catch (RuntimeException e) {
            System.err.println("No se pudo conectar con MongoDB (" + e.getClass().getSimpleName()
                    + "): el servidor funciona solo en memoria");
            System.err.println("Causa: " + sinSecretos(e.getMessage()));
            return new MemoriaRepositorioMensajes();
        }
    }
}
