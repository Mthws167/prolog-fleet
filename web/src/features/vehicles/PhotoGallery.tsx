import { useState } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { vehicleApi } from '@/api/endpoints';
import { ApiError } from '@/api/http';
import type { VehicleDetails, VehiclePhoto } from '@/api/types';
import { Card, FileDropzone, Modal, Spinner, useToast } from '@/design-system';
import { useAuthenticatedImage } from '@/hooks/useAuthenticatedImage';
import { formatDateTime } from '@/lib/format';
import { queryKeys } from '@/lib/queryKeys';
import styles from './PhotoGallery.module.css';

function Thumb({ vehicleId, photo, onOpen }: { vehicleId: number; photo: VehiclePhoto; onOpen: (url: string) => void }) {
  const { url, isLoading, isError } = useAuthenticatedImage(['vehicle-photo', vehicleId, photo.id], () => vehicleApi.photoBlob(vehicleId, photo.id));
  return (
    <button type="button" className={styles.thumb} onClick={() => url && onOpen(url)} disabled={!url} aria-label={`Ampliar foto ${photo.fileName}`}>
      {isLoading && <Spinner />}
      {isError && <span className={styles.thumbError}>Falha ao carregar</span>}
      {url && <img src={url} alt={photo.fileName} loading="lazy" />}
      <span className={styles.caption}>{formatDateTime(photo.uploadedAt)}</span>
    </button>
  );
}

export function PhotoGallery({ vehicle }: { vehicle: VehicleDetails }) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const [preview, setPreview] = useState<string | null>(null);

  const upload = useMutation({
    mutationFn: (file: File) => vehicleApi.uploadPhoto(vehicle.id, file),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: queryKeys.vehicle(vehicle.id) });
      toast.success('Foto enviada.');
    },
    onError: (error) => toast.error(ApiError.from(error).message),
  });

  return (
    <Card title="Fotos de registro" subtitle={`${vehicle.photos.length} foto(s)`}>
      <div className={styles.grid}>
        {vehicle.photos.map((photo) => (
          <Thumb key={photo.id} vehicleId={vehicle.id} photo={photo} onOpen={setPreview} />
        ))}
        <FileDropzone
          label={upload.isPending ? 'Enviando...' : 'Adicionar foto'}
          hint="JPG, PNG ou WEBP até 5 MB"
          accept=".jpg,.jpeg,.png,.webp"
          maxSizeMb={5}
          disabled={upload.isPending}
          onFile={(file) => upload.mutate(file)}
          onReject={toast.error}
        />
      </div>
      <Modal open={Boolean(preview)} onClose={() => setPreview(null)} title="Foto do veículo" size="lg">
        {preview && <img src={preview} alt="Foto ampliada do veículo" className={styles.preview} />}
      </Modal>
    </Card>
  );
}
