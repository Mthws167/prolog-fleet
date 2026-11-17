package com.prolog.fleet.application.shared;

import com.prolog.fleet.domain.shared.BusinessRuleException;

import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import java.util.Optional;
import java.util.Set;

/**
 * Detecta o tipo real do arquivo pela assinatura (magic bytes), sem confiar na extensão nem no
 * Content-Type enviado pelo client.
 */
public final class FileTypeDetector {

    public static final String JPEG = "image/jpeg";
    public static final String PNG = "image/png";
    public static final String WEBP = "image/webp";
    public static final String PDF = "application/pdf";
    public static final String MP4 = "video/mp4";
    public static final String QUICKTIME = "video/quicktime";

    public static final Set<String> IMAGES = Set.of(JPEG, PNG, WEBP);
    public static final Set<String> ATTACHMENTS = Set.of(JPEG, PNG, WEBP, PDF, MP4, QUICKTIME);

    private static final byte[] JPEG_SIG = {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF};
    private static final byte[] PNG_SIG = {(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A};
    private static final byte[] PDF_SIG = "%PDF-".getBytes(StandardCharsets.US_ASCII);
    private static final byte[] RIFF = "RIFF".getBytes(StandardCharsets.US_ASCII);
    private static final byte[] WEBP_TAG = "WEBP".getBytes(StandardCharsets.US_ASCII);
    private static final byte[] FTYP = "ftyp".getBytes(StandardCharsets.US_ASCII);
    private static final byte[] QT_BRAND = "qt  ".getBytes(StandardCharsets.US_ASCII);

    private FileTypeDetector() {
    }

    public static Optional<String> detect(byte[] content) {
        if (content == null) {
            return Optional.empty();
        }
        if (startsWith(content, 0, JPEG_SIG)) {
            return Optional.of(JPEG);
        }
        if (startsWith(content, 0, PNG_SIG)) {
            return Optional.of(PNG);
        }
        if (startsWith(content, 0, PDF_SIG)) {
            return Optional.of(PDF);
        }
        if (startsWith(content, 0, RIFF) && startsWith(content, 8, WEBP_TAG)) {
            return Optional.of(WEBP);
        }
        if (startsWith(content, 4, FTYP)) {
            return Optional.of(startsWith(content, 8, QT_BRAND) ? QUICKTIME : MP4);
        }
        return Optional.empty();
    }

    /** Valida tamanho e tipo; devolve o content-type detectado. */
    public static String requireAllowed(UploadedFile file, Set<String> allowed, long maxBytes) {
        if (file == null || file.size() == 0) {
            throw new BusinessRuleException("EMPTY_FILE", "Arquivo vazio");
        }
        if (file.size() > maxBytes) {
            throw new BusinessRuleException("FILE_TOO_LARGE",
                    "Arquivo excede o limite de " + (maxBytes / (1024 * 1024)) + " MB");
        }
        return detect(file.content())
                .filter(allowed::contains)
                .orElseThrow(() -> new BusinessRuleException("UNSUPPORTED_FILE_TYPE",
                        "Tipo de arquivo não suportado. Permitidos: " + String.join(", ", allowed.stream().sorted().toList())));
    }

    /** Remove caminhos e caracteres de controle do nome original, mantendo-o apenas para exibição. */
    public static String sanitizeFileName(String name) {
        if (name == null || name.isBlank()) {
            return "arquivo";
        }
        String base = name.replace("\\", "/");
        base = base.substring(base.lastIndexOf('/') + 1);
        base = base.replaceAll("[\\p{Cntrl}\"<>|:*?]", "_").trim();
        if (base.isEmpty()) {
            return "arquivo";
        }
        return base.length() > 150 ? base.substring(base.length() - 150) : base;
    }

    private static boolean startsWith(byte[] content, int offset, byte[] signature) {
        if (content.length < offset + signature.length) {
            return false;
        }
        return Arrays.equals(content, offset, offset + signature.length, signature, 0, signature.length);
    }
}
