import {
  forwardRef,
  useId,
  type InputHTMLAttributes,
  type ReactNode,
  type SelectHTMLAttributes,
  type TextareaHTMLAttributes,
} from 'react';
import clsx from 'clsx';
import styles from './Field.module.css';

interface FieldShellProps {
  id: string;
  label: string;
  error?: string;
  hint?: string;
  required?: boolean;
  children: ReactNode;
  className?: string;
}

function FieldShell({ id, label, error, hint, required, children, className }: FieldShellProps) {
  return (
    <div className={clsx(styles.field, className)}>
      <label htmlFor={id} className={styles.label}>
        {label}
        {required && (
          <span className={styles.required} aria-hidden="true">
            {' '}*
          </span>
        )}
      </label>
      {children}
      {error ? (
        <p id={`${id}-error`} className={styles.error} role="alert">
          {error}
        </p>
      ) : (
        hint && (
          <p id={`${id}-hint`} className={styles.hint}>
            {hint}
          </p>
        )
      )}
    </div>
  );
}

function describedBy(id: string, error?: string, hint?: string) {
  if (error) return `${id}-error`;
  if (hint) return `${id}-hint`;
  return undefined;
}

interface CommonProps {
  label: string;
  error?: string;
  hint?: string;
  containerClassName?: string;
}

export type TextFieldProps = CommonProps & InputHTMLAttributes<HTMLInputElement> & { suffix?: string };

export const TextField = forwardRef<HTMLInputElement, TextFieldProps>(function TextField(
  { label, error, hint, containerClassName, id, required, suffix, className, ...rest },
  ref,
) {
  const generated = useId();
  const inputId = id ?? generated;
  return (
    <FieldShell id={inputId} label={label} error={error} hint={hint} required={required} className={containerClassName}>
      <div className={clsx(styles.control, error && styles.invalid)}>
        <input
          ref={ref}
          id={inputId}
          className={clsx(styles.input, className)}
          aria-invalid={Boolean(error)}
          aria-describedby={describedBy(inputId, error, hint)}
          aria-required={required || undefined}
          {...rest}
        />
        {suffix && <span className={styles.suffix}>{suffix}</span>}
      </div>
    </FieldShell>
  );
});

export interface SelectOption {
  value: string | number;
  label: string;
}

export type SelectFieldProps = CommonProps &
  SelectHTMLAttributes<HTMLSelectElement> & { options: SelectOption[]; placeholder?: string };

export const SelectField = forwardRef<HTMLSelectElement, SelectFieldProps>(function SelectField(
  { label, error, hint, containerClassName, id, required, options, placeholder, className, ...rest },
  ref,
) {
  const generated = useId();
  const selectId = id ?? generated;
  return (
    <FieldShell id={selectId} label={label} error={error} hint={hint} required={required} className={containerClassName}>
      <div className={clsx(styles.control, styles.selectControl, error && styles.invalid)}>
        <select
          ref={ref}
          id={selectId}
          className={clsx(styles.input, styles.select, className)}
          aria-invalid={Boolean(error)}
          aria-describedby={describedBy(selectId, error, hint)}
          aria-required={required || undefined}
          {...rest}
        >
          {placeholder !== undefined && <option value="">{placeholder}</option>}
          {options.map((option) => (
            <option key={option.value} value={option.value}>
              {option.label}
            </option>
          ))}
        </select>
      </div>
    </FieldShell>
  );
});

export type TextAreaFieldProps = CommonProps & TextareaHTMLAttributes<HTMLTextAreaElement>;

export const TextAreaField = forwardRef<HTMLTextAreaElement, TextAreaFieldProps>(function TextAreaField(
  { label, error, hint, containerClassName, id, required, className, rows = 3, ...rest },
  ref,
) {
  const generated = useId();
  const areaId = id ?? generated;
  return (
    <FieldShell id={areaId} label={label} error={error} hint={hint} required={required} className={containerClassName}>
      <div className={clsx(styles.control, error && styles.invalid)}>
        <textarea
          ref={ref}
          id={areaId}
          rows={rows}
          className={clsx(styles.input, styles.textarea, className)}
          aria-invalid={Boolean(error)}
          aria-describedby={describedBy(areaId, error, hint)}
          aria-required={required || undefined}
          {...rest}
        />
      </div>
    </FieldShell>
  );
});
