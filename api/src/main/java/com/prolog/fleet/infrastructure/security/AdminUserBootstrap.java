package com.prolog.fleet.infrastructure.security;

import com.prolog.fleet.application.auth.PasswordHasher;
import com.prolog.fleet.domain.user.User;
import com.prolog.fleet.domain.user.UserRepository;
import com.prolog.fleet.domain.user.UserRole;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * Cria o usuário administrador a partir de variáveis de ambiente, se ainda não existir.
 * Credenciais nunca ficam versionadas em migrations.
 */
@Component
class AdminUserBootstrap implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(AdminUserBootstrap.class);

    private final UserRepository users;
    private final PasswordHasher hasher;
    private final SecurityProperties properties;

    AdminUserBootstrap(UserRepository users, PasswordHasher hasher, SecurityProperties properties) {
        this.users = users;
        this.hasher = hasher;
        this.properties = properties;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        SecurityProperties.Admin admin = properties.admin();
        if (admin.username() == null || admin.username().isBlank()
                || admin.password() == null || admin.password().isBlank()) {
            log.warn("APP_ADMIN_USERNAME/APP_ADMIN_PASSWORD não definidos: nenhum usuário administrador foi criado");
            return;
        }
        String username = admin.username().trim().toLowerCase();
        if (users.existsByUsername(username)) {
            return;
        }
        if (admin.password().length() < 8) {
            throw new IllegalStateException("APP_ADMIN_PASSWORD deve ter pelo menos 8 caracteres");
        }
        String name = admin.name() == null || admin.name().isBlank() ? "Administrador" : admin.name();
        users.save(User.create(username, hasher.hash(admin.password()), name, UserRole.ADMIN));
        log.info("Usuário administrador {} criado", username);
    }
}
