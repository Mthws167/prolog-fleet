package com.prolog.fleet.application.serviceorder;

import com.prolog.fleet.domain.catalog.Collaborator;
import com.prolog.fleet.domain.catalog.Supplier;
import com.prolog.fleet.domain.serviceorder.ServiceOrder;
import com.prolog.fleet.domain.serviceorder.ServiceOrderAttachment;
import com.prolog.fleet.domain.vehicle.Vehicle;

import java.util.List;

/** Visões de leitura de OS com os dados relacionados já resolvidos. */
public final class ServiceOrderViews {

    private ServiceOrderViews() {
    }

    /** Linha da listagem. */
    public record Summary(ServiceOrder order, Vehicle vehicle, Collaborator collaborator, Supplier supplier) {
    }

    /** Detalhe completo. */
    public record Details(ServiceOrder order, Vehicle vehicle, Collaborator collaborator, Supplier supplier,
                          List<ServiceOrderAttachment> attachments) {
    }
}
