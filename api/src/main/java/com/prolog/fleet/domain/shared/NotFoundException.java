package com.prolog.fleet.domain.shared;

/**
 * Recurso inexistente. O {@code code} vem do recurso ({@code VEHICLE_NOT_FOUND}, {@code TIRE_NOT_FOUND}...),
 * estável e independente do texto em português mostrado ao usuário.
 */
public class NotFoundException extends DomainException {

    /** Recursos que podem não existir, com o nome exibido e o gênero usado na mensagem. */
    public enum Resource {
        ATTACHMENT("Anexo", false),
        COLLABORATOR("Colaborador", false),
        FILE("Arquivo", false),
        PRODUCT("Produto", false),
        SERVICE_ORDER("Ordem de serviço", true),
        SERVICE_ORDER_ITEM("Item da OS", false),
        SERVICE_TYPE("Tipo de serviço", false),
        SUPPLIER("Fornecedor", false),
        TIRE("Pneu", false),
        USER("Usuário", false),
        VEHICLE("Veículo", false),
        VEHICLE_PHOTO("Foto", true),
        VEHICLE_TYPE("Tipo de veículo", false);

        private final String label;
        private final boolean feminine;

        Resource(String label, boolean feminine) {
            this.label = label;
            this.feminine = feminine;
        }

        public String code() {
            return name() + "_NOT_FOUND";
        }
    }

    public NotFoundException(Resource resource, Object id) {
        super(resource.code(), String.format("%s %s não encontrad%s", resource.label, id, resource.feminine ? "a" : "o"));
    }
}
