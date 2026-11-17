import { useEffect, useId, useRef, useState, type KeyboardEvent, type ReactNode } from 'react';
import { ChevronDown, Search, X } from 'lucide-react';
import clsx from 'clsx';
import { Spinner } from '../Spinner/Spinner';
import fieldStyles from '../Field/Field.module.css';
import styles from './Combobox.module.css';

export interface ComboboxProps<T> {
  label: string;
  /** Opções já filtradas pelo servidor para o termo atual. */
  options: T[];
  selected: T | null;
  onSelect: (item: T | null) => void;
  /** Disparado a cada digitação; quem usa o componente faz o debounce e a busca. */
  onSearch: (term: string) => void;
  getKey: (item: T) => string | number;
  getLabel: (item: T) => string;
  renderOption?: (item: T) => ReactNode;
  loading?: boolean;
  loadError?: string;
  required?: boolean;
  disabled?: boolean;
  error?: string;
  hint?: string;
  placeholder?: string;
  name?: string;
}

/**
 * Combobox acessível (padrão ARIA 1.2 "list autocomplete") com busca no servidor: escala para qualquer
 * quantidade de registros, ao contrário de um <select> com tudo carregado. A lista abre abaixo do campo,
 * no fluxo do layout (não sobrepõe outros elementos nem é cortada dentro de modais).
 */
export function Combobox<T>({
  label,
  options,
  selected,
  onSelect,
  onSearch,
  getKey,
  getLabel,
  renderOption,
  loading = false,
  loadError,
  required,
  disabled,
  error,
  hint,
  placeholder = 'Digite para buscar',
  name,
}: ComboboxProps<T>) {
  const id = useId();
  const listId = `${id}-list`;
  const inputRef = useRef<HTMLInputElement>(null);
  const [open, setOpen] = useState(false);
  const [term, setTerm] = useState(selected ? getLabel(selected) : '');
  const [active, setActive] = useState(-1);

  // Mantém o texto do campo em sincronia com a seleção vinda de fora (ex.: valor pré-carregado).
  const selectedLabel = selected ? getLabel(selected) : '';
  useEffect(() => {
    if (!open) setTerm(selectedLabel);
  }, [selectedLabel, open]);

  // Reinicia o item ativo só quando o conjunto de opções muda (não a cada render).
  const optionKeys = options.map(getKey).join('|');
  useEffect(() => setActive(optionKeys ? 0 : -1), [optionKeys]);

  function openList() {
    if (disabled) return;
    setOpen(true);
    onSearch(selected ? '' : term);
  }

  function choose(item: T) {
    onSelect(item);
    setTerm(getLabel(item));
    setOpen(false);
  }

  function close() {
    setOpen(false);
    setTerm(selectedLabel);
  }

  function onKeyDown(event: KeyboardEvent<HTMLInputElement>) {
    if (event.key === 'ArrowDown') {
      event.preventDefault();
      if (!open) openList();
      else setActive((i) => Math.min(i + 1, options.length - 1));
    } else if (event.key === 'ArrowUp') {
      event.preventDefault();
      setActive((i) => Math.max(i - 1, 0));
    } else if (event.key === 'Enter') {
      if (open && active >= 0 && options[active]) {
        event.preventDefault();
        choose(options[active]);
      }
    } else if (event.key === 'Escape') {
      if (open) {
        event.preventDefault();
        event.stopPropagation();
        close();
      }
    }
  }

  const activeId = open && active >= 0 && options[active] ? `${id}-opt-${getKey(options[active])}` : undefined;
  const describedBy = error ? `${id}-error` : hint ? `${id}-hint` : undefined;

  return (
    <div className={fieldStyles.field}>
      <label htmlFor={id} className={fieldStyles.label}>
        {label}
        {required && (
          <span className={fieldStyles.required} aria-hidden="true">
            {' '}*
          </span>
        )}
      </label>
      <div className={clsx(fieldStyles.control, error && fieldStyles.invalid)}>
        <Search size={16} className={styles.icon} aria-hidden="true" />
        <input
          ref={inputRef}
          id={id}
          name={name}
          role="combobox"
          aria-autocomplete="list"
          aria-expanded={open}
          aria-controls={listId}
          aria-activedescendant={activeId}
          aria-invalid={Boolean(error)}
          aria-required={required || undefined}
          aria-describedby={describedBy}
          autoComplete="off"
          className={fieldStyles.input}
          placeholder={placeholder}
          value={term}
          disabled={disabled}
          onFocus={openList}
          onClick={() => !open && openList()}
          onBlur={() => window.setTimeout(close, 120)}
          onKeyDown={onKeyDown}
          onChange={(e) => {
            setTerm(e.target.value);
            setOpen(true);
            if (selected) onSelect(null);
            onSearch(e.target.value);
          }}
        />
        {loading && open ? (
          <span className={styles.trailing}>
            <Spinner size={16} />
          </span>
        ) : selected && !disabled ? (
          <button
            type="button"
            className={styles.trailingButton}
            aria-label={`Limpar ${label.toLowerCase()}`}
            onMouseDown={(e) => e.preventDefault()}
            onClick={() => {
              onSelect(null);
              setTerm('');
              onSearch('');
              inputRef.current?.focus();
            }}
          >
            <X size={16} />
          </button>
        ) : (
          <ChevronDown size={16} className={styles.trailing} aria-hidden="true" />
        )}
      </div>
      <ul id={listId} role="listbox" aria-label={label} className={styles.list} hidden={!open}>
        {loadError ? (
          <li className={styles.message} role="presentation">
            {loadError}
          </li>
        ) : options.length === 0 ? (
          <li className={styles.message} role="presentation">
            {loading ? 'Buscando...' : 'Nenhum resultado'}
          </li>
        ) : (
          options.map((item, index) => (
            <li
              key={getKey(item)}
              id={`${id}-opt-${getKey(item)}`}
              role="option"
              aria-selected={selected ? getKey(selected) === getKey(item) : false}
              className={clsx(styles.option, index === active && styles.active)}
              onMouseDown={(e) => e.preventDefault()}
              onMouseEnter={() => setActive(index)}
              onClick={() => choose(item)}
            >
              {renderOption ? renderOption(item) : getLabel(item)}
            </li>
          ))
        )}
      </ul>
      {error ? (
        <p id={`${id}-error`} className={fieldStyles.error} role="alert">
          {error}
        </p>
      ) : (
        hint && (
          <p id={`${id}-hint`} className={fieldStyles.hint}>
            {hint}
          </p>
        )
      )}
    </div>
  );
}
