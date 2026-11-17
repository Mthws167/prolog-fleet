package com.prolog.fleet.infrastructure.security;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.HttpStatus;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.time.Clock;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Limita tentativas de login por IP (janela fixa) para mitigar força bruta.
 * Em memória: suficiente para uma instância; com várias réplicas, trocar por um store compartilhado (Redis).
 */
class LoginRateLimitFilter extends OncePerRequestFilter {

    static final String LOGIN_PATH = "/api/v1/auth/login";

    private final Map<String, Window> windows = new ConcurrentHashMap<>();
    private final SecurityProperties.LoginRateLimit limit;
    private final ProblemResponseWriter writer;
    private final Clock clock;

    LoginRateLimitFilter(SecurityProperties.LoginRateLimit limit, ProblemResponseWriter writer, Clock clock) {
        this.limit = limit;
        this.writer = writer;
        this.clock = clock;
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return !("POST".equals(request.getMethod()) && LOGIN_PATH.equals(request.getRequestURI()));
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        Instant now = clock.instant();
        if (windows.size() > 10_000) {
            windows.values().removeIf(w -> w.isExpired(now, limit));
        }
        Window window = windows.compute(request.getRemoteAddr(),
                (ip, current) -> current == null || current.isExpired(now, limit) ? new Window(now, 1) : current.increment());
        if (window.count() > limit.maxAttempts()) {
            long retryAfter = Math.max(1, limit.window().minusMillis(now.toEpochMilli() - window.start().toEpochMilli()).toSeconds());
            response.setHeader("Retry-After", String.valueOf(retryAfter));
            writer.write(response, HttpStatus.TOO_MANY_REQUESTS, "TOO_MANY_LOGIN_ATTEMPTS",
                    "Muitas tentativas de login. Tente novamente em " + retryAfter + " segundos.");
            return;
        }
        chain.doFilter(request, response);
    }

    private record Window(Instant start, int count) {

        Window increment() {
            return new Window(start, count + 1);
        }

        boolean isExpired(Instant now, SecurityProperties.LoginRateLimit limit) {
            return !now.isBefore(start.plus(limit.window()));
        }
    }
}
