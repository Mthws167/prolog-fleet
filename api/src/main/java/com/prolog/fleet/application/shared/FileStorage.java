package com.prolog.fleet.application.shared;

import java.io.InputStream;

/** Porta de saída para armazenamento de binários (disco local, S3...). */
public interface FileStorage {

    /** Armazena o conteúdo e devolve a chave gerada pelo armazenamento (nunca o nome original). */
    String store(byte[] content);

    InputStream open(String key);

    void delete(String key);
}
