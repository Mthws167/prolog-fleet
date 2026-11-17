import { describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter } from 'react-router-dom';
import { Button, DataTable, FileDropzone, Modal, Pagination, TextField } from '@/design-system';

describe('Button', () => {
  it('fica desabilitado e sinaliza carregamento', () => {
    render(<Button loading>Salvar</Button>);
    const button = screen.getByRole('button', { name: /salvar/i });
    expect(button).toBeDisabled();
    expect(button).toHaveAttribute('aria-busy', 'true');
  });
});

describe('TextField', () => {
  it('associa label, erro e aria-invalid', () => {
    render(<TextField label="Placa" error="Placa inválida" required />);
    const input = screen.getByLabelText(/placa/i);
    expect(input).toHaveAttribute('aria-invalid', 'true');
    expect(input).toHaveAccessibleDescription('Placa inválida');
  });
});

describe('Modal', () => {
  it('é um diálogo acessível que fecha com ESC e pelo botão', async () => {
    const onClose = vi.fn();
    render(
      <Modal open title="Vincular pneu" onClose={onClose}>
        <input aria-label="busca" />
      </Modal>,
    );
    const dialog = screen.getByRole('dialog', { name: 'Vincular pneu' });
    expect(dialog).toHaveAttribute('aria-modal', 'true');
    await userEvent.keyboard('{Escape}');
    expect(onClose).toHaveBeenCalledTimes(1);
    await userEvent.click(screen.getByRole('button', { name: 'Fechar' }));
    expect(onClose).toHaveBeenCalledTimes(2);
  });

  it('não fecha com ESC enquanto ocupado', async () => {
    const onClose = vi.fn();
    render(
      <Modal open busy title="Salvando" onClose={onClose}>
        conteúdo
      </Modal>,
    );
    await userEvent.keyboard('{Escape}');
    expect(onClose).not.toHaveBeenCalled();
  });
});

describe('DataTable', () => {
  it('renderiza cabeçalhos, células e link na coluna principal', () => {
    render(
      <MemoryRouter>
        <DataTable
          caption="Veículos"
          columns={[
            { key: 'plate', header: 'Placa', primary: true, render: (r: { id: number; plate: string }) => r.plate },
            { key: 'id', header: 'Id', render: (r) => r.id },
          ]}
          rows={[{ id: 1, plate: 'ABC1D23' }]}
          rowKey={(r) => r.id}
          rowHref={(r) => `/veiculos/${r.id}`}
        />
      </MemoryRouter>,
    );
    expect(screen.getByRole('columnheader', { name: 'Placa' })).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'ABC1D23' })).toHaveAttribute('href', '/veiculos/1');
  });
});

describe('Pagination', () => {
  it('desabilita anterior na primeira página e navega para a próxima', async () => {
    const onChange = vi.fn();
    render(<Pagination page={0} totalPages={3} totalElements={25} onChange={onChange} />);
    expect(screen.getByRole('button', { name: /anterior/i })).toBeDisabled();
    await userEvent.click(screen.getByRole('button', { name: /próxima/i }));
    expect(onChange).toHaveBeenCalledWith(1);
    expect(screen.getByText(/25 registros/)).toBeInTheDocument();
  });
});

describe('FileDropzone', () => {
  it('rejeita extensão não permitida e arquivo grande antes de enviar', async () => {
    const onFile = vi.fn();
    const onReject = vi.fn();
    render(<FileDropzone label="Enviar" hint="" accept=".png" maxSizeMb={1} onFile={onFile} onReject={onReject} />);
    const input = screen.getByLabelText(/enviar/i);
    await userEvent.upload(input, new File(['x'], 'doc.pdf', { type: 'application/pdf' }), { applyAccept: false });
    expect(onReject).toHaveBeenCalledWith(expect.stringContaining('não permitido'));
    await userEvent.upload(input, new File([new Uint8Array(2 * 1024 * 1024)], 'foto.png', { type: 'image/png' }));
    expect(onReject).toHaveBeenLastCalledWith('Arquivo maior que 1 MB');
    await userEvent.upload(input, new File(['ok'], 'foto.png', { type: 'image/png' }));
    expect(onFile).toHaveBeenCalledTimes(1);
  });
});
