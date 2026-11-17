import styles from './Spinner.module.css';

export function Spinner({ size = 24, label }: { size?: number; label?: string }) {
  return (
    <span className={styles.wrapper} role={label ? 'status' : undefined}>
      <span className={styles.spinner} style={{ width: size, height: size }} aria-hidden="true" />
      {label && <span className="visually-hidden">{label}</span>}
    </span>
  );
}
