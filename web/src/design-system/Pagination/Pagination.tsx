import { ChevronLeft, ChevronRight } from 'lucide-react';
import { Button } from '../Button/Button';
import styles from './Pagination.module.css';

interface PaginationProps {
  page: number;
  totalPages: number;
  totalElements: number;
  onChange: (page: number) => void;
}

/** Paginação simples (anterior/próxima) com contagem; page é base 0, como na API. */
export function Pagination({ page, totalPages, totalElements, onChange }: PaginationProps) {
  if (totalElements === 0) return null;
  const last = Math.max(totalPages - 1, 0);
  return (
    <nav className={styles.pagination} aria-label="Paginação">
      <p className={styles.summary}>
        {totalElements} {totalElements === 1 ? 'registro' : 'registros'} · página {page + 1} de {Math.max(totalPages, 1)}
      </p>
      <div className={styles.buttons}>
        <Button variant="secondary" size="sm" icon={<ChevronLeft size={16} />} disabled={page <= 0} onClick={() => onChange(page - 1)}>
          Anterior
        </Button>
        <Button variant="secondary" size="sm" disabled={page >= last} onClick={() => onChange(page + 1)}>
          Próxima
          <ChevronRight size={16} aria-hidden="true" />
        </Button>
      </div>
    </nav>
  );
}
