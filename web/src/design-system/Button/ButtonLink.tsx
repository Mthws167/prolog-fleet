import type { ReactNode } from 'react';
import { Link, type LinkProps } from 'react-router-dom';
import clsx from 'clsx';
import type { ButtonVariant } from './Button';
import styles from './Button.module.css';

interface ButtonLinkProps extends LinkProps {
  variant?: ButtonVariant;
  size?: 'sm' | 'md';
  icon?: ReactNode;
}

/** Navegação com aparência de botão (um único elemento interativo, HTML válido). */
export function ButtonLink({ variant = 'primary', size = 'md', icon, className, children, ...rest }: ButtonLinkProps) {
  return (
    <Link className={clsx(styles.button, styles[variant], styles[size], styles.link, className)} {...rest}>
      {icon}
      <span>{children}</span>
    </Link>
  );
}
