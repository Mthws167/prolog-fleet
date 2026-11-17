import { useState } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { Download, FileText, Image as ImageIcon, Video } from 'lucide-react';
import { serviceOrderApi } from '@/api/endpoints';
import { ApiError } from '@/api/http';
import type { Attachment, ServiceOrderDetails } from '@/api/types';
import { Button, Card, FileDropzone, SelectField, useToast } from '@/design-system';
import { downloadBlob } from '@/lib/download';
import { formatBytes, formatDateTime } from '@/lib/format';
import { queryKeys } from '@/lib/queryKeys';
import styles from './ServiceOrders.module.css';

function iconFor(contentType: string) {
  if (contentType.startsWith('image/')) return <ImageIcon size={18} aria-hidden="true" />;
  if (contentType.startsWith('video/')) return <Video size={18} aria-hidden="true" />;
  return <FileText size={18} aria-hidden="true" />;
}

export function AttachmentsCard({ order }: { order: ServiceOrderDetails }) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const [itemId, setItemId] = useState('');
  const [downloading, setDownloading] = useState<number | null>(null);

  const upload = useMutation({
    mutationFn: (file: File) => serviceOrderApi.uploadAttachment(order.id, file, itemId ? Number(itemId) : null),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: queryKeys.serviceOrder(order.id) });
      toast.success('Anexo enviado.');
    },
    onError: (error) => toast.error(ApiError.from(error).message),
  });

  async function download(attachment: Attachment) {
    setDownloading(attachment.id);
    try {
      downloadBlob(await serviceOrderApi.attachmentBlob(order.id, attachment.id), attachment.fileName);
    } catch (error) {
      toast.error(ApiError.from(error).message);
    } finally {
      setDownloading(null);
    }
  }

  const itemLabel = (id: number | null) => {
    const index = order.items.findIndex((i) => i.id === id);
    return index >= 0 ? `Item ${index + 1}` : 'OS';
  };

  return (
    <Card title="Anexos" subtitle="Fotos, PDFs e vídeos que comprovam ou detalham o serviço">
      {order.attachments.length > 0 && (
        <ul className={styles.attachments}>
          {order.attachments.map((a) => (
            <li key={a.id} className={styles.attachment}>
              <span className={styles.attachmentName}>
                {iconFor(a.contentType)}
                <span>
                  {a.fileName}
                  <br />
                  <span className={styles.attachmentMeta}>
                    {itemLabel(a.itemId)} · {formatBytes(a.sizeBytes)} · {formatDateTime(a.uploadedAt)}
                  </span>
                </span>
              </span>
              <Button variant="ghost" size="sm" icon={<Download size={16} />} loading={downloading === a.id} onClick={() => download(a)}>
                Baixar
              </Button>
            </li>
          ))}
        </ul>
      )}
      <div style={{ display: 'grid', gap: 'var(--space-3)' }}>
        <SelectField
          label="Vincular anexo a"
          value={itemId}
          onChange={(e) => setItemId(e.target.value)}
          placeholder="OS inteira"
          options={order.items.map((item, index) => ({ value: item.id, label: `Item ${index + 1}: ${item.description}` }))}
        />
        <FileDropzone
          label={upload.isPending ? 'Enviando...' : 'Enviar anexo'}
          hint="JPG, PNG, WEBP, PDF, MP4 ou MOV até 25 MB"
          accept=".jpg,.jpeg,.png,.webp,.pdf,.mp4,.mov"
          maxSizeMb={25}
          disabled={upload.isPending}
          onFile={(file) => upload.mutate(file)}
          onReject={toast.error}
        />
      </div>
    </Card>
  );
}
