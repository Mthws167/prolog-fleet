import { useId, useRef, useState, type DragEvent } from 'react';
import { UploadCloud } from 'lucide-react';
import clsx from 'clsx';
import styles from './FileDropzone.module.css';

interface FileDropzoneProps {
  label: string;
  accept: string;
  hint: string;
  maxSizeMb: number;
  disabled?: boolean;
  onFile: (file: File) => void;
  onReject: (message: string) => void;
}

/** Área de envio (clique ou arraste). Valida tamanho e extensão antes de enviar; a API valida o conteúdo real. */
export function FileDropzone({ label, accept, hint, maxSizeMb, disabled, onFile, onReject }: FileDropzoneProps) {
  const id = useId();
  const inputRef = useRef<HTMLInputElement>(null);
  const [dragging, setDragging] = useState(false);

  function handle(file: File | undefined) {
    if (!file) return;
    const accepted = accept.split(',').map((a) => a.trim().toLowerCase());
    const extension = `.${file.name.split('.').pop()?.toLowerCase()}`;
    if (!accepted.includes(extension)) {
      onReject(`Tipo de arquivo não permitido. Aceitos: ${accepted.join(', ')}`);
      return;
    }
    if (file.size > maxSizeMb * 1024 * 1024) {
      onReject(`Arquivo maior que ${maxSizeMb} MB`);
      return;
    }
    onFile(file);
  }

  function onDrop(event: DragEvent<HTMLLabelElement>) {
    event.preventDefault();
    setDragging(false);
    if (!disabled) handle(event.dataTransfer.files[0]);
  }

  return (
    <label
      htmlFor={id}
      className={clsx(styles.zone, dragging && styles.dragging, disabled && styles.disabled)}
      onDragOver={(e) => {
        e.preventDefault();
        if (!disabled) setDragging(true);
      }}
      onDragLeave={() => setDragging(false)}
      onDrop={onDrop}
    >
      <UploadCloud size={24} aria-hidden="true" />
      <span className={styles.label}>{label}</span>
      <span className={styles.hint}>{hint}</span>
      <input
        ref={inputRef}
        id={id}
        type="file"
        accept={accept}
        className="visually-hidden"
        disabled={disabled}
        onChange={(e) => {
          handle(e.target.files?.[0]);
          if (inputRef.current) inputRef.current.value = '';
        }}
      />
    </label>
  );
}
