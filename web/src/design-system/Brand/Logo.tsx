import clsx from 'clsx';
import styles from './Logo.module.css';

/** Marca: símbolo de chevrons (padrão gráfico do manual) + nome em Prompt. */
export function Logo({ inverse = false, compact = false }: { inverse?: boolean; compact?: boolean }) {
  return (
    <span className={clsx(styles.logo, inverse && styles.inverse)}>
      <svg viewBox="0 0 40 40" className={styles.mark} aria-hidden="true">
        <rect width="40" height="40" rx="11" className={styles.markBg} />
        <path d="M11 22 20 14l9 8" className={styles.chevronTop} />
        <path d="M11 30 20 22l9 8" className={styles.chevronBottom} />
      </svg>
      {!compact && <span className={styles.word}>Prolog</span>}
      <span className="visually-hidden">{compact ? 'Prolog' : ''} Gestão de frota</span>
    </span>
  );
}
