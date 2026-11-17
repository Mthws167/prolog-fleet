package com.prolog.fleet.infrastructure.persistence.entity;

import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import java.time.Instant;

@Entity
@Table(name = "service_order_attachment")
@Getter
@Setter
@NoArgsConstructor
public class AttachmentEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private Long serviceOrderId;
    private Long itemId;
    private String fileName;
    private String contentType;
    private long sizeBytes;
    private String storageKey;
    private Instant uploadedAt;
}
