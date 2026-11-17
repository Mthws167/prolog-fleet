package com.prolog.fleet.domain.serviceorder;

import java.util.List;
import java.util.Optional;

public interface ServiceOrderAttachmentRepository {

    ServiceOrderAttachment save(ServiceOrderAttachment attachment);

    List<ServiceOrderAttachment> findByServiceOrderId(Long serviceOrderId);

    Optional<ServiceOrderAttachment> findByIdAndServiceOrderId(Long id, Long serviceOrderId);
}
