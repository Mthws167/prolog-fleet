import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { catalogApi } from '@/api/endpoints';
import type { Collaborator, CollaboratorRole } from '@/api/types';
import { SelectField, TextField, useToast, type Column } from '@/design-system';
import { applyApiErrors } from '@/lib/forms';
import { collaboratorRole, toOptions } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import { CatalogPage } from './CatalogPage';
import { CreateModal } from './CreateModal';
import grid from '@/components/Grid.module.css';

const columns: Column<Collaborator>[] = [
  { key: 'name', header: 'Colaborador', primary: true, render: (c) => c.name },
  { key: 'role', header: 'Função', render: (c) => collaboratorRole[c.role] },
];

const schema = z.object({
  name: z.string().trim().min(1, 'Informe o nome').max(120, 'Máximo de 120 caracteres'),
  role: z.enum(['MECHANIC', 'TIRE_TECHNICIAN', 'PAINTER', 'ELECTRICIAN', 'OTHER'], { error: 'Selecione a função' }),
});
type FormValues = z.output<typeof schema>;
type FormValuesInput = z.input<typeof schema>;

function CreateCollaborator({ open, onClose }: { open: boolean; onClose: () => void }) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const { register, handleSubmit, formState, setError, reset } = useForm<FormValuesInput, unknown, FormValues>({ resolver: zodResolver(schema) });
  const mutation = useMutation({
    mutationFn: (v: FormValues) => catalogApi.createCollaborator(v),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: queryKeys.collaboratorsAll });
      toast.success('Colaborador cadastrado.');
      close();
    },
    onError: (error) => toast.error(applyApiErrors(error, setError)),
  });
  function close() {
    reset();
    onClose();
  }
  return (
    <CreateModal open={open} title="Novo colaborador" formId="collaborator-form" loading={mutation.isPending} onClose={close}>
      <form id="collaborator-form" className={grid.stack} onSubmit={handleSubmit((v) => mutation.mutate(v))} noValidate>
        <TextField label="Nome" required error={formState.errors.name?.message} data-autofocus {...register('name')} />
        <SelectField label="Função" required placeholder="Selecione" options={toOptions(collaboratorRole)} error={formState.errors.role?.message} {...register('role')} />
      </form>
    </CreateModal>
  );
}

export default function CollaboratorsPage() {
  return (
    <CatalogPage
      title="Colaboradores"
      subtitle="Responsáveis pelas ordens de serviço internas"
      searchPlaceholder="Nome do colaborador"
      createLabel="Novo colaborador"
      queryKey={queryKeys.collaborators}
      fetcher={({ search, page, size, extra }) => catalogApi.collaborators({ search, page, size, role: extra.role as CollaboratorRole | '' })}
      columns={columns}
      rowKey={(c) => c.id}
      extraKeys={['role']}
      extraFilters={(values, setFilter) => (
        <SelectField label="Função" value={values.role} onChange={(e) => setFilter('role', e.target.value)} options={toOptions(collaboratorRole)} placeholder="Todas" />
      )}
      renderCreate={(open, onClose) => <CreateCollaborator open={open} onClose={onClose} />}
    />
  );
}
