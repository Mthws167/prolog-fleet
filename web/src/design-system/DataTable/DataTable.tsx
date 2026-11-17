import type { ReactNode } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import styles from './DataTable.module.css';

export interface Column<T> {
  key: string;
  header: string;
  render: (row: T) => ReactNode;
  align?: 'left' | 'right';
  /** Coluna principal: vira o título do cartão no celular. */
  primary?: boolean;
}

interface DataTableProps<T> {
  columns: Column<T>[];
  rows: T[];
  rowKey: (row: T) => string | number;
  /** Quando informado, a célula principal vira um link navegável por teclado. */
  rowHref?: (row: T) => string;
  caption: string;
}

/**
 * Tabela semântica que, abaixo de 768px, vira uma lista de cartões (mesmo HTML, só CSS),
 * evitando rolagem horizontal e quebra de layout no celular.
 */
export function DataTable<T>({ columns, rows, rowKey, rowHref, caption }: DataTableProps<T>) {
  return (
    <div className={styles.wrapper}>
      <table className={styles.table}>
        <caption className="visually-hidden">{caption}</caption>
        <thead>
          <tr>
            {columns.map((column) => (
              <th key={column.key} scope="col" className={clsx(column.align === 'right' && styles.right)}>
                {column.header}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr key={rowKey(row)} className={clsx(rowHref && styles.clickable)}>
              {columns.map((column) => (
                <td
                  key={column.key}
                  data-label={column.header}
                  className={clsx(column.align === 'right' && styles.right, column.primary && styles.primaryCell)}
                >
                  {column.primary && rowHref ? (
                    <Link to={rowHref(row)} className={styles.rowLink}>
                      {column.render(row)}
                    </Link>
                  ) : (
                    column.render(row)
                  )}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
