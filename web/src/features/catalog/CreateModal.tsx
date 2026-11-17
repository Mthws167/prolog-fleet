import type { ReactNode } from 'react';
import { Button, Modal } from '@/design-system';

interface CreateModalProps {
  open: boolean;
  title: string;
  formId: string;
  loading: boolean;
  onClose: () => void;
  children: ReactNode;
}

export function CreateModal({ open, title, formId, loading, onClose, children }: CreateModalProps) {
  return (
    <Modal
      open={open}
      title={title}
      onClose={onClose}
      busy={loading}
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={loading}>
            Cancelar
          </Button>
          <Button type="submit" form={formId} loading={loading}>
            Salvar
          </Button>
        </>
      }
    >
      {children}
    </Modal>
  );
}
