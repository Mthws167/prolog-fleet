package com.prolog.fleet.domain.catalog;

import com.prolog.fleet.domain.shared.Guard;

/** Colaborador da própria empresa, responsável por OS internas. */
public record Collaborator(Long id, String name, CollaboratorRole role) {

    public static Collaborator create(String name, CollaboratorRole role) {
        return new Collaborator(null, Guard.requireText(name, "Nome", 120), Guard.requireNonNull(role, "Função"));
    }
}
