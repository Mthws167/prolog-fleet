import { useState } from 'react';
import { describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Combobox } from './Combobox';

interface Item {
  id: number;
  name: string;
}

const ALL: Item[] = [
  { id: 1, name: 'Carlos Mendes' },
  { id: 2, name: 'Ana Souza' },
  { id: 3, name: 'Marcos Lima' },
];

function Harness({ onSearch = vi.fn(), initial = null }: { onSearch?: (term: string) => void; initial?: Item | null }) {
  const [selected, setSelected] = useState<Item | null>(initial);
  const [term, setTerm] = useState('');
  const options = ALL.filter((i) => i.name.toLowerCase().includes(term.toLowerCase()));
  return (
    <>
      <Combobox<Item>
        label="Responsável"
        options={options}
        selected={selected}
        onSelect={setSelected}
        onSearch={(t) => {
          setTerm(t);
          onSearch(t);
        }}
        getKey={(i) => i.id}
        getLabel={(i) => i.name}
      />
      <output data-testid="value">{selected?.name ?? 'nenhum'}</output>
    </>
  );
}

describe('Combobox', () => {
  it('segue o padrão ARIA de combobox e abre a lista ao focar', async () => {
    render(<Harness />);
    const input = screen.getByRole('combobox', { name: 'Responsável' });
    expect(input).toHaveAttribute('aria-expanded', 'false');
    await userEvent.click(input);
    expect(input).toHaveAttribute('aria-expanded', 'true');
    expect(screen.getAllByRole('option')).toHaveLength(3);
  });

  it('repassa o termo digitado para a busca e seleciona pelo teclado', async () => {
    const onSearch = vi.fn();
    render(<Harness onSearch={onSearch} />);
    const input = screen.getByRole('combobox', { name: 'Responsável' });
    await userEvent.type(input, 'ma');
    expect(onSearch).toHaveBeenLastCalledWith('ma');
    expect(screen.getAllByRole('option').map((o) => o.textContent)).toEqual(['Marcos Lima']);

    await userEvent.keyboard('{Enter}');
    expect(screen.getByTestId('value')).toHaveTextContent('Marcos Lima');
    expect(input).toHaveValue('Marcos Lima');
    expect(input).toHaveAttribute('aria-expanded', 'false');
  });

  it('navega com setas, indica a opção ativa e fecha com ESC sem selecionar', async () => {
    render(<Harness />);
    const input = screen.getByRole('combobox', { name: 'Responsável' });
    await userEvent.click(input);
    await userEvent.keyboard('{ArrowDown}');
    const active = input.getAttribute('aria-activedescendant');
    expect(document.getElementById(active!)).toHaveTextContent('Ana Souza');
    await userEvent.keyboard('{Escape}');
    expect(input).toHaveAttribute('aria-expanded', 'false');
    expect(screen.getByTestId('value')).toHaveTextContent('nenhum');
  });

  it('mostra a seleção inicial e permite limpar', async () => {
    render(<Harness initial={ALL[1]} />);
    const input = screen.getByRole('combobox', { name: 'Responsável' });
    expect(input).toHaveValue('Ana Souza');
    await userEvent.click(screen.getByRole('button', { name: 'Limpar responsável' }));
    expect(screen.getByTestId('value')).toHaveTextContent('nenhum');
    expect(input).toHaveValue('');
  });
});
