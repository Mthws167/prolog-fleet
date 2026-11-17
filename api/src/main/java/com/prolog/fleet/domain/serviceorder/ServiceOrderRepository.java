package com.prolog.fleet.domain.serviceorder;

import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;

import java.util.Optional;

public interface ServiceOrderRepository {

    Optional<ServiceOrder> findById(Long id);

    /**
     * Carrega a OS bloqueando-a até o fim da transação. Alterações nos itens (adicionar, resolver) passam
     * por aqui para serem serializadas: sem isso, duas resoluções simultâneas não se enxergam, a OS pode
     * ficar aberta com todos os itens resolvidos e um item pode ser resolvido duas vezes.
     */
    Optional<ServiceOrder> findByIdForUpdate(Long id);

    ServiceOrder save(ServiceOrder serviceOrder);

    PageResult<ServiceOrder> search(ServiceOrderFilter filter, PageQuery page);
}
