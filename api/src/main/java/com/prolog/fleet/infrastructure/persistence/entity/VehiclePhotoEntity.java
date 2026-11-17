package com.prolog.fleet.infrastructure.persistence.entity;

import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import java.time.Instant;

@Entity
@Table(name = "vehicle_photo")
@Getter
@Setter
@NoArgsConstructor
public class VehiclePhotoEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private Long vehicleId;
    private String fileName;
    private String contentType;
    private long sizeBytes;
    private String storageKey;
    private Instant uploadedAt;
}
