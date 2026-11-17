package com.prolog.fleet.domain.user;

import com.prolog.fleet.domain.shared.Guard;

/** Usuário que acessa a API. A senha é sempre armazenada como hash. */
public record User(Long id, String username, String passwordHash, String name, UserRole role, boolean active) {

    public static User create(String username, String passwordHash, String name, UserRole role) {
        return new User(null,
                Guard.requireText(username, "Usuário", 60).toLowerCase(),
                Guard.requireText(passwordHash, "Senha", 255),
                Guard.requireText(name, "Nome", 120),
                Guard.requireNonNull(role, "Perfil"),
                true);
    }

    /** Mesmo usuário com outra senha (já em hash). */
    public User withPasswordHash(String newPasswordHash) {
        return new User(id, username, Guard.requireText(newPasswordHash, "Senha", 255), name, role, active);
    }
}
