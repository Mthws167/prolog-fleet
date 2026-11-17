package com.prolog.fleet.application.shared;

/** Arquivo recebido do client, já em memória (limitado pelo tamanho máximo de upload). */
public record UploadedFile(String originalName, byte[] content) {

    public long size() {
        return content.length;
    }
}
