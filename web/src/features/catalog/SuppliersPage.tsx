import { Controller, useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { catalogApi } from '@/api/endpoints';
import type { Supplier } from '@/api/types';
import { TextField, useToast, type Column } from '@/design-system';
import { applyApiErrors } from '@/lib/forms';
import { maskCnpj } from '@/lib/format';
import { queryKeys } from '@/lib/queryKeys';
import { isValidCnpj } from '@/lib/validation';
import { CatalogPage } from './CatalogPage';
import { CreateModal } from './CreateModal';
import grid from '@/components/Grid.module.css';

const columns: Column<Supplier>[] = [
  { key: 'name', header: 'Fornecedor', primary: true, render: (s) => s.name },
  { key: 'cnpj', header: 'CNPJ', render: (s) => s.cnpj },
];

const schema = z.object({
  name: z.string().trim().min(1, 'Informe o nome').max(120, 'Máximo de 120 caracteres'),
  cnpj: z.string().refine(isValidCnpj, 'CNPJ inválido'),
});
type FormValues = z.output<typeof schema>;
type FormValuesInput = z.input<typeof schema>;

function CreateSupplier({ open, onClose }: { open: boolean; onClose: () => void }) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const { register, control, handleSubmit, formState, setError, reset } = useForm<FormValuesInput, unknown, FormValues>({ resolver: zodResolver(schema), defaultValues: { name: '', cnpj: '' } });
  const mutation = useMutation({
    mutationFn: (v: FormValues) => catalogApi.createSupplier(v),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: queryKeys.suppliersAll });
      toast.success('Fornecedor cadastrado.');
      close();
    },
    onError: (error) => toast.error(applyApiErrors(error, setError)),
  });
  function close() {
    reset();
    onClose();
  }
  return (
    <CreateModal open={open} title="Novo fornecedor" formId="supplier-form" loading={mutation.isPending} onClose={close}>
      <form id="supplier-form" className={grid.stack} onSubmit={handleSubmit((v) => mutation.mutate(v))} noValidate>
        <TextField label="Razão social" required error={formState.errors.name?.message} data-autofocus {...register('name')} />
        <Controller
          control={control}
          name="cnpj"
          render={({ field }) => (
            <TextField
              label="CNPJ"
              required
              inputMode="numeric"
              placeholder="00.000.000/0000-00"
              error={formState.errors.cnpj?.message}
              {...field}
              onChange={(e) => field.onChange(maskCnpj(e.target.value))}
            />
          )}
        />
      </form>
    </CreateModal>
  );
}

export default function SuppliersPage() {
  return (
    <CatalogPage
      title="Fornecedores"
      subtitle="Empresas que executam ordens de serviço externas"
      searchPlaceholder="Nome ou CNPJ"
      createLabel="Novo fornecedor"
      queryKey={queryKeys.suppliers}
      fetcher={({ search, page, size }) => catalogApi.suppliers({ search, page, size })}
      columns={columns}
      rowKey={(s) => s.id}
      renderCreate={(open, onClose) => <CreateSupplier open={open} onClose={onClose} />}
    />
  );
}
