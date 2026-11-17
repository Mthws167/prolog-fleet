package com.prolog.fleet.domain.serviceorder;

import java.time.Instant;

/** Anexo (foto, PDF, vídeo) que comprova ou detalha o serviço. O item é opcional. */
public record ServiceOrderAttachment(Long id, Long serviceOrderId, Long itemId, String fileName, String contentType,
                                     long sizeBytes, String storageKey, Instant uploadedAt) {
}
