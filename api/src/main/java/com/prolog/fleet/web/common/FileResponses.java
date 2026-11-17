package com.prolog.fleet.web.common;

import com.prolog.fleet.application.shared.FileContent;
import org.springframework.core.io.InputStreamResource;
import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.multipart.MultipartFile;
import com.prolog.fleet.application.shared.UploadedFile;
import com.prolog.fleet.domain.shared.BusinessRuleException;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.time.Duration;

/** Conversões de arquivos entre HTTP e a camada de aplicação. */
public final class FileResponses {

    private FileResponses() {
    }

    public static UploadedFile toUploaded(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw new BusinessRuleException("EMPTY_FILE", "Arquivo vazio");
        }
        try {
            return new UploadedFile(file.getOriginalFilename(), file.getBytes());
        } catch (IOException e) {
            throw new UncheckedIOException("Falha ao ler o arquivo enviado", e);
        }
    }

    /**
     * Imagens são exibidas inline; demais tipos são sempre baixados. O header CSP "sandbox" impede que
     * qualquer conteúdo servido execute scripts no contexto da API.
     */
    public static ResponseEntity<InputStreamResource> toResponse(FileContent file) {
        boolean inline = file.contentType().startsWith("image/");
        ContentDisposition disposition = (inline ? ContentDisposition.inline() : ContentDisposition.attachment())
                .filename(file.fileName(), StandardCharsets.UTF_8)
                .build();
        return ResponseEntity.ok()
                .contentType(MediaType.parseMediaType(file.contentType()))
                .contentLength(file.size())
                .header(HttpHeaders.CONTENT_DISPOSITION, disposition.toString())
                .header("Content-Security-Policy", "sandbox; default-src 'none'")
                .cacheControl(CacheControl.maxAge(Duration.ofMinutes(5)).cachePrivate())
                .body(new InputStreamResource(file.stream()));
    }
}
