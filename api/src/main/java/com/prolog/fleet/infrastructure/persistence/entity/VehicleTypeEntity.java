package com.prolog.fleet.infrastructure.persistence.entity;

import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "vehicle_type")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class VehicleTypeEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private String name;

    @OneToMany(mappedBy = "vehicleType", fetch = FetchType.LAZY)
    @org.hibernate.annotations.BatchSize(size = 20)
    private List<TirePositionEntity> positions = new ArrayList<>();
}
