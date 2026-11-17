package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.vehicle.VehiclePhoto;
import com.prolog.fleet.domain.vehicle.VehiclePhotoRepository;
import com.prolog.fleet.infrastructure.persistence.entity.VehiclePhotoEntity;
import com.prolog.fleet.infrastructure.persistence.repository.VehiclePhotoJpaRepository;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Optional;

@Component
class VehiclePhotoPersistenceAdapter implements VehiclePhotoRepository {

    private final VehiclePhotoJpaRepository photos;

    VehiclePhotoPersistenceAdapter(VehiclePhotoJpaRepository photos) {
        this.photos = photos;
    }

    @Override
    public VehiclePhoto save(VehiclePhoto photo) {
        VehiclePhotoEntity entity = new VehiclePhotoEntity();
        entity.setVehicleId(photo.vehicleId());
        entity.setFileName(photo.fileName());
        entity.setContentType(photo.contentType());
        entity.setSizeBytes(photo.sizeBytes());
        entity.setStorageKey(photo.storageKey());
        entity.setUploadedAt(photo.uploadedAt());
        return toDomain(photos.save(entity));
    }

    @Override
    public List<VehiclePhoto> findByVehicleId(Long vehicleId) {
        return photos.findByVehicleIdOrderByUploadedAtDesc(vehicleId).stream()
                .map(VehiclePhotoPersistenceAdapter::toDomain).toList();
    }

    @Override
    public Optional<VehiclePhoto> findByIdAndVehicleId(Long id, Long vehicleId) {
        return photos.findByIdAndVehicleId(id, vehicleId).map(VehiclePhotoPersistenceAdapter::toDomain);
    }

    private static VehiclePhoto toDomain(VehiclePhotoEntity e) {
        return new VehiclePhoto(e.getId(), e.getVehicleId(), e.getFileName(), e.getContentType(), e.getSizeBytes(),
                e.getStorageKey(), e.getUploadedAt());
    }
}
