package com.prolog.fleet.infrastructure.config;

import com.prolog.fleet.application.shared.UploadLimits;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.util.unit.DataSize;

import java.time.Clock;

@Configuration
class AppConfig {

    /** Relógio injetável: permite testar regras dependentes de data. */
    @Bean
    Clock clock() {
        return Clock.systemUTC();
    }

    @Bean
    UploadLimits uploadLimits(@Value("${app.upload.photo-max-size}") DataSize photoMax,
                              @Value("${app.upload.attachment-max-size}") DataSize attachmentMax) {
        return new UploadLimits(photoMax.toBytes(), attachmentMax.toBytes());
    }
}
