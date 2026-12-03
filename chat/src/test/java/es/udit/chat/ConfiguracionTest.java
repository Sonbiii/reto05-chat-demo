package es.udit.chat;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import org.junit.jupiter.api.Test;

/** Comprueba que el archivo .env se lee bien (sin usar el .env de verdad). */
class ConfiguracionTest {

    @Test
    void leeUnValorDelArchivoEnvAunqueLleveIgualesYComillas() throws IOException {
        Path archivo = Files.createTempFile("prueba", ".env");
        try {
            Files.writeString(archivo, String.join("\n",
                    "# comentario que se ignora",
                    "",
                    "MONGODB_DB=udit_chat",
                    "MONGODB_URI=\"mongodb+srv://u:p@host/?retryWrites=true&w=majority\""),
                    StandardCharsets.UTF_8);

            assertEquals("udit_chat", Configuracion.leerDeArchivo(archivo, "MONGODB_DB"));
            assertEquals("mongodb+srv://u:p@host/?retryWrites=true&w=majority",
                    Configuracion.leerDeArchivo(archivo, "MONGODB_URI"));
            assertNull(Configuracion.leerDeArchivo(archivo, "NO_EXISTE"));
        } finally {
            Files.deleteIfExists(archivo);
        }
    }

    @Test
    void losMensajesDeErrorNuncaMuestranLaCadenaDeConexion() {
        String texto = Configuracion.sinSecretos(
                "Fallo con mongodb+srv://usuario:secreto@cluster0.abc.mongodb.net/?w=majority al conectar");

        assertEquals(false, texto.contains("secreto"));
        assertEquals("Fallo con <cadena de conexión oculta> al conectar", texto);
    }
}
