package com.prolog.fleet.application.serviceorder;

import com.prolog.fleet.application.shared.FileContent;
import com.prolog.fleet.application.shared.FileStorage;
import com.prolog.fleet.application.shared.FileTypeDetector;
import com.prolog.fleet.application.shared.UploadLimits;
import com.prolog.fleet.application.shared.UploadedFile;
import com.prolog.fleet.domain.serviceorder.ServiceOrder;
import com.prolog.fleet.domain.serviceorder.ServiceOrderAttachment;
import com.prolog.fleet.domain.serviceorder.ServiceOrderAttachmentRepository;
import com.prolog.fleet.domain.shared.NotFoundException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;

/** Anexos da OS (fotos, PDFs, vídeos). Podem ser enviados mesmo após o fechamento, como comprovação. */
@Service
public class AttachmentService {

    private final ServiceOrderService orders;
    private final ServiceOrderAttachmentRepository attachments;
    private final FileStorage storage;
    private final UploadLimits limits;
    private final Clock clock;

    public AttachmentService(ServiceOrderService orders, ServiceOrderAttachmentRepository attachments,
                             FileStorage storage, UploadLimits limits, Clock clock) {
        this.orders = orders;
        this.attachments = attachments;
        this.storage = storage;
        this.limits = limits;
        this.clock = clock;
    }

    @Transactional
    public ServiceOrderAttachment upload(Long serviceOrderId, Long itemId, UploadedFile file) {
        ServiceOrder order = orders.require(serviceOrderId);
        if (itemId != null) {
            order.findItem(itemId);
        }
        String contentType = FileTypeDetector.requireAllowed(file, FileTypeDetector.ATTACHMENTS,
                limits.attachmentMaxBytes());
        String key = storage.store(file.content());
        try {
            return attachments.save(new ServiceOrderAttachment(null, serviceOrderId, itemId,
                    FileTypeDetector.sanitizeFileName(file.originalName()), contentType, file.size(), key,
                    clock.instant()));
        } catch (RuntimeException e) {
            storage.delete(key);
            throw e;
        }
    }

    @Transactional(readOnly = true)
    public FileContent download(Long serviceOrderId, Long attachmentId) {
        ServiceOrderAttachment attachment = attachments.findByIdAndServiceOrderId(attachmentId, serviceOrderId)
                .orElseThrow(() -> new NotFoundException(NotFoundException.Resource.ATTACHMENT, attachmentId));
        return new FileContent(attachment.fileName(), attachment.contentType(), attachment.sizeBytes(),
                storage.open(attachment.storageKey()));
    }
}
