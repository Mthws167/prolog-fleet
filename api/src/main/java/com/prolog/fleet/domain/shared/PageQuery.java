package com.prolog.fleet.domain.shared;

/**
 * Pedido de página independente de framework.
 *
 * @param page      índice da página (base 0)
 * @param size      tamanho da página (1..100)
 * @param sort      campo de ordenação já validado contra uma lista permitida
 * @param ascending direção da ordenação
 */
public record PageQuery(int page, int size, String sort, boolean ascending) {

    public static final int MAX_SIZE = 100;

    public PageQuery {
        if (page < 0) {
            throw new BusinessRuleException("INVALID_PAGE", "A página deve ser maior ou igual a zero");
        }
        if (size < 1 || size > MAX_SIZE) {
            throw new BusinessRuleException("INVALID_PAGE_SIZE", "O tamanho da página deve estar entre 1 e " + MAX_SIZE);
        }
    }
}
