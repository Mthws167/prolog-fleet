package com.prolog.fleet.application.auth;

import com.prolog.fleet.domain.user.User;

import java.time.Instant;

/** Porta para emissão de tokens de acesso. */
public interface TokenIssuer {

    IssuedToken issue(User user);

    record IssuedToken(String value, Instant expiresAt) {
    }
}
