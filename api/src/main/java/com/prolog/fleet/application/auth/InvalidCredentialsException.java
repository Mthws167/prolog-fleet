package com.prolog.fleet.application.auth;

/** Credenciais inválidas. Mensagem genérica para não revelar se o usuário existe. */
public class InvalidCredentialsException extends RuntimeException {

    public InvalidCredentialsException() {
        super("Usuário ou senha inválidos");
    }
}
