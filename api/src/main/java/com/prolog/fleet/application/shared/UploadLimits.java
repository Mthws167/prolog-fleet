package com.prolog.fleet.application.shared;

/** Limites de upload configuráveis (bytes). */
public record UploadLimits(long photoMaxBytes, long attachmentMaxBytes) {
}
