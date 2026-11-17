package com.prolog.fleet.infrastructure.persistence.entity;

import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import java.math.BigDecimal;
import java.time.Instant;

@Entity
@Table(name = "tire")
@Getter
@Setter
@NoArgsConstructor
public class TireEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private String fireNumber;
    private String brand;
    private int widthMm;
    private int aspectRatio;
    private BigDecimal rimInches;
    private BigDecimal acquisitionCost;
    private String status;
    private BigDecimal recommendedPressurePsi;
    private BigDecimal currentPressurePsi;
    private Instant pressureMeasuredAt;
    private Instant createdAt;

    @Version
    private Long version;
}
