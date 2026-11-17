import type { ReactNode } from 'react';
import { Link } from 'react-router-dom';
import styles from './StatTile.module.css';

interface StatTileProps {
  label: string;
  value: ReactNode;
  icon: ReactNode;
  to: string;
  hint?: string;
}

export function StatTile({ label, value, icon, to, hint }: StatTileProps) {
  return (
    <Link to={to} className={styles.tile}>
      <span className={styles.icon} aria-hidden="true">
        {icon}
      </span>
      <span className={styles.content}>
        <span className={styles.label}>{label}</span>
        <span className={styles.value}>{value}</span>
        {hint && <span className={styles.hint}>{hint}</span>}
      </span>
    </Link>
  );
}
