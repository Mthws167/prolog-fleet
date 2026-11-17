package com.prolog.fleet.application.auth;

/** Porta para hash e verificação de senhas. */
public interface PasswordHasher {

    String hash(String rawPassword);

    boolean matches(String rawPassword, String hash);
}
