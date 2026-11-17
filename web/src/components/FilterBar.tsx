import type { ReactNode } from 'react';
import styles from './FilterBar.module.css';

/** Linha de filtros que quebra em colunas conforme a largura (sem rolagem horizontal). */
export function FilterBar({ children }: { children: ReactNode }) {
  return (
    <div className={styles.bar} role="search">
      {children}
    </div>
  );
}
