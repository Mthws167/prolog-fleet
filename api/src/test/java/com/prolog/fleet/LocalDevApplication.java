package com.prolog.fleet;

import io.zonky.test.db.postgres.embedded.EmbeddedPostgres;
import org.springframework.boot.SpringApplication;

import java.io.IOException;

/**
 * Executa a API localmente SEM Docker, usando um PostgreSQL real embarcado (dados recriados a cada execução).
 * Uso: {@code mvn spring-boot:test-run} (ver README). Não é empacotado no artefato final.
 */
public final class LocalDevApplication {

    private LocalDevApplication() {
    }

    public static void main(String[] args) throws IOException {
        int port = Integer.parseInt(System.getProperty("embedded.db.port", "54329"));
        EmbeddedPostgres postgres = EmbeddedPostgres.builder().setPort(port).start();
        Runtime.getRuntime().addShutdownHook(new Thread(() -> {
            try {
                postgres.close();
            } catch (IOException ignored) {
                // encerrando
            }
        }));
        setDefault("DB_URL", "jdbc:postgresql://localhost:" + port + "/postgres");
        setDefault("DB_USERNAME", "postgres");
        setDefault("DB_PASSWORD", "postgres");
        setDefault("APP_JWT_SECRET", "local-dev-secret-change-me-0123456789abcdef");
        setDefault("APP_ADMIN_USERNAME", "admin");
        setDefault("APP_ADMIN_PASSWORD", "Prolog@2026");
        setDefault("APP_STORAGE_PATH", "target/local-uploads");
        SpringApplication.run(FleetApiApplication.class, args);
    }

    private static void setDefault(String key, String value) {
        if (System.getenv(key) == null && System.getProperty(key) == null) {
            System.setProperty(key, value);
        }
    }
}
