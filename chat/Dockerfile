# Imagen para publicar el servidor WebSocket en Render.
# Render no tiene Java "de serie", así que le damos una receta (Docker) que
# compila el proyecto con Maven y lo arranca con Java 17.

# Etapa 1: compilar. Esta imagen ya trae Maven y el JDK 17.
FROM maven:3.9-eclipse-temurin-17 AS compilacion
WORKDIR /chat
COPY pom.xml .
COPY src ./src
# Lo mismo que hacemos en local: compilar y copiar las librerías a target/dependency.
RUN mvn -q -B compile dependency:copy-dependencies -DincludeScope=runtime

# Etapa 2: ejecutar. Solo el JRE y lo compilado (imagen más pequeña, sin Maven).
FROM eclipse-temurin:17-jre
WORKDIR /chat
COPY --from=compilacion /chat/target/classes ./classes
COPY --from=compilacion /chat/target/dependency ./dependency
# Render indica el puerto en la variable PORT (ServidorWebSocket ya la lee).
# MONGODB_URI se configura en Render como variable de entorno: nunca va en la imagen.
EXPOSE 8080
CMD ["java", "-cp", "classes:dependency/*", "es.udit.chat.ServidorWebSocket"]
