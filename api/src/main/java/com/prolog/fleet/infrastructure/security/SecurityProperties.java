package com.prolog.fleet.infrastructure.security;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.validation.annotation.Validated;

import java.time.Duration;
import java.util.List;

/** Configuração de segurança. A aplicação não sobe com segredo JWT ausente ou curto. */
@Validated
@ConfigurationProperties(prefix = "app.security")
public record SecurityProperties(
        @NotBlank @Size(min = 32, message = "app.security.jwt-secret deve ter pelo menos 32 caracteres")
        String jwtSecret,
        @NotNull Duration tokenTtl,
        @NotNull List<String> allowedOrigins,
        boolean publicApiDocs,
        @Valid @NotNull Admin admin,
        @Valid @NotNull LoginRateLimit loginRateLimit) {

    public record Admin(String username, String password, String name) {
    }

    public record LoginRateLimit(@Min(1) int maxAttempts, @NotNull Duration window) {
    }
}
