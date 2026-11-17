package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.serviceorder.ServiceOrderAttachment;
import com.prolog.fleet.domain.serviceorder.ServiceOrderAttachmentRepository;
import com.prolog.fleet.infrastructure.persistence.entity.AttachmentEntity;
import com.prolog.fleet.infrastructure.persistence.repository.AttachmentJpaRepository;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Optional;

@Component
class AttachmentPersistenceAdapter implements ServiceOrderAttachmentRepository {

    private final AttachmentJpaRepository attachments;

    AttachmentPersistenceAdapter(AttachmentJpaRepository attachments) {
        this.attachments = attachments;
    }

    @Override
    public ServiceOrderAttachment save(ServiceOrderAttachment attachment) {
        AttachmentEntity entity = new AttachmentEntity();
        entity.setServiceOrderId(attachment.serviceOrderId());
        entity.setItemId(attachment.itemId());
        entity.setFileName(attachment.fileName());
        entity.setContentType(attachment.contentType());
        entity.setSizeBytes(attachment.sizeBytes());
        entity.setStorageKey(attachment.storageKey());
        entity.setUploadedAt(attachment.uploadedAt());
        return toDomain(attachments.saveAndFlush(entity));
    }

    @Override
    public List<ServiceOrderAttachment> findByServiceOrderId(Long serviceOrderId) {
        return attachments.findByServiceOrderIdOrderByUploadedAtDesc(serviceOrderId).stream()
                .map(AttachmentPersistenceAdapter::toDomain).toList();
    }

    @Override
    public Optional<ServiceOrderAttachment> findByIdAndServiceOrderId(Long id, Long serviceOrderId) {
        return attachments.findByIdAndServiceOrderId(id, serviceOrderId).map(AttachmentPersistenceAdapter::toDomain);
    }

    private static ServiceOrderAttachment toDomain(AttachmentEntity e) {
        return new ServiceOrderAttachment(e.getId(), e.getServiceOrderId(), e.getItemId(), e.getFileName(),
                e.getContentType(), e.getSizeBytes(), e.getStorageKey(), e.getUploadedAt());
    }
}
