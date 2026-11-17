package com.prolog.fleet.application.auth;

import com.prolog.fleet.domain.user.User;
import com.prolog.fleet.domain.user.UserRole;

/** Dados públicos do usuário autenticado (sem hash de senha). */
public record AuthenticatedUser(Long id, String username, String name, UserRole role) {

    public static AuthenticatedUser from(User user) {
        return new AuthenticatedUser(user.id(), user.username(), user.name(), user.role());
    }
}
