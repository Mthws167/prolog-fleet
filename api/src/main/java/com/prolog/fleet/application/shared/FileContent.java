package com.prolog.fleet.application.shared;

import java.io.InputStream;

/** Arquivo pronto para download. */
public record FileContent(String fileName, String contentType, long size, InputStream stream) {
}
