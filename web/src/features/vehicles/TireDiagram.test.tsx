import { describe, expect, it, vi } from 'vitest';
import { render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { TireDiagram } from './TireDiagram';
import { db } from '@/test/db';

describe('TireDiagram', () => {
  it('mostra os eixos com posições ocupadas e livres na ordem física', async () => {
    const onSelect = vi.fn();
    render(<TireDiagram slots={db.vehicles[0].positions} onSelect={onSelect} />);

    const axles = screen.getAllByRole('listitem');
    expect(axles).toHaveLength(2);
    expect(within(axles[0]).getByText(/Eixo 1 · Dianteiro/)).toBeInTheDocument();
    // Lado esquerdo do eixo duplo: externo (211) antes do interno (212); lado direito: interno (222) antes do externo (221)
    const codes = within(axles[1]).getAllByRole('button').map((b) => b.textContent?.slice(0, 3));
    expect(codes).toEqual(['211', '212', '222', '221']);

    const occupied = screen.getByRole('button', { name: /posição 111: pneu PN0001/ });
    await userEvent.click(occupied);
    expect(onSelect).toHaveBeenCalledWith(expect.objectContaining({ tire: expect.objectContaining({ fireNumber: 'PN0001' }) }));

    await userEvent.click(screen.getByRole('button', { name: /posição 121: livre/ }));
    expect(onSelect).toHaveBeenLastCalledWith(expect.objectContaining({ tire: null }));
  });
});
