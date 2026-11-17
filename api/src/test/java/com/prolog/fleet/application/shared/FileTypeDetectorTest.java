package com.prolog.fleet.application.shared;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import org.junit.jupiter.api.Test;

import java.nio.charset.StandardCharsets;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class FileTypeDetectorTest {

    public static final byte[] PNG = {(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0};
    public static final byte[] PDF = "%PDF-1.7 test".getBytes(StandardCharsets.US_ASCII);

    @Test
    void detectsBySignatureNotByName() {
        assertThat(FileTypeDetector.detect(PNG)).contains(FileTypeDetector.PNG);
        assertThat(FileTypeDetector.detect(PDF)).contains(FileTypeDetector.PDF);
        assertThat(FileTypeDetector.detect(new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 0})).contains(FileTypeDetector.JPEG);
        assertThat(FileTypeDetector.detect("<html>".getBytes(StandardCharsets.US_ASCII))).isEmpty();
    }

    @Test
    void rejectsDisallowedTypeEmptyAndOversized() {
        assertThatThrownBy(() -> FileTypeDetector.requireAllowed(new UploadedFile("a.png", PDF), FileTypeDetector.IMAGES, 1000))
                .extracting("code").isEqualTo("UNSUPPORTED_FILE_TYPE");
        assertThatThrownBy(() -> FileTypeDetector.requireAllowed(new UploadedFile("a.png", new byte[0]), FileTypeDetector.IMAGES, 1000))
                .isInstanceOf(BusinessRuleException.class);
        assertThatThrownBy(() -> FileTypeDetector.requireAllowed(new UploadedFile("a.png", PNG), FileTypeDetector.IMAGES, 5))
                .extracting("code").isEqualTo("FILE_TOO_LARGE");
        assertThat(FileTypeDetector.requireAllowed(new UploadedFile("a.pdf", PDF), FileTypeDetector.ATTACHMENTS, 1000))
                .isEqualTo(FileTypeDetector.PDF);
    }

    @Test
    void sanitizesFileNames() {
        assertThat(FileTypeDetector.sanitizeFileName("../../etc/passwd")).isEqualTo("passwd");
        assertThat(FileTypeDetector.sanitizeFileName("C:\\fotos\\caminhao<1>.png")).isEqualTo("caminhao_1_.png");
        assertThat(FileTypeDetector.sanitizeFileName(null)).isEqualTo("arquivo");
    }
}
