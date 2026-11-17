import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { catalogApi } from '@/api/endpoints';
import type { MeasurementUnit, Product } from '@/api/types';
import { SelectField, TextField, useToast, type Column } from '@/design-system';
import { applyApiErrors } from '@/lib/forms';
import { formatCurrency, formatDecimal } from '@/lib/format';
import { measurementUnit, toOptions } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import { maxDecimals, numberField } from '@/lib/validation';
import { CatalogPage } from './CatalogPage';
import { CreateModal } from './CreateModal';
import grid from '@/components/Grid.module.css';

const columns: Column<Product>[] = [
  { key: 'name', header: 'Produto', primary: true, render: (p) => p.name },
  { key: 'unit', header: 'Unidade', render: (p) => measurementUnit[p.unit].label },
  { key: 'cost', header: 'Custo unitário', align: 'right', render: (p) => formatCurrency(p.unitCost) },
  { key: 'stock', header: 'Estoque', align: 'right', render: (p) => `${formatDecimal(p.stockQuantity)} ${measurementUnit[p.unit].short}` },
];

const schema = z.object({
  name: z.string().trim().min(1, 'Informe o nome').max(100, 'Máximo de 100 caracteres'),
  unit: z.enum(['UNIT', 'LITER', 'KILOGRAM', 'METER'], { error: 'Selecione a unidade' }),
  unitCost: numberField(z.number().min(0, 'Não pode ser negativo').refine((n) => maxDecimals(n, 2), 'Use no máximo duas casas decimais')),
  stockQuantity: numberField(z.number().min(0, 'Não pode ser negativa').refine((n) => maxDecimals(n, 3), 'Use no máximo três casas decimais')),
});
type FormValues = z.output<typeof schema>;
type FormValuesInput = z.input<typeof schema>;

function CreateProduct({ open, onClose }: { open: boolean; onClose: () => void }) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const { register, handleSubmit, formState, setError, reset } = useForm<FormValuesInput, unknown, FormValues>({ resolver: zodResolver(schema) });
  const mutation = useMutation({
    mutationFn: (v: FormValues) => catalogApi.createProduct({ ...v, unit: v.unit as MeasurementUnit }),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: queryKeys.productsAll });
      toast.success('Produto cadastrado.');
      close();
    },
    onError: (error) => toast.error(applyApiErrors(error, setError)),
  });
  function close() {
    reset();
    onClose();
  }
  return (
    <CreateModal open={open} title="Novo produto" formId="product-form" loading={mutation.isPending} onClose={close}>
      <form id="product-form" className={grid.two} onSubmit={handleSubmit((v) => mutation.mutate(v))} noValidate>
        <TextField label="Nome" required containerClassName={grid.full} error={formState.errors.name?.message} data-autofocus {...register('name')} />
        <SelectField label="Unidade" required placeholder="Selecione" options={toOptions(measurementUnit)} error={formState.errors.unit?.message} {...register('unit')} />
        <TextField label="Custo unitário" required type="number" step="0.01" suffix="R$" error={formState.errors.unitCost?.message} {...register('unitCost')} />
        <TextField label="Quantidade em estoque" required type="number" step="0.001" containerClassName={grid.full} error={formState.errors.stockQuantity?.message} {...register('stockQuantity')} />
      </form>
    </CreateModal>
  );
}

export default function ProductsPage() {
  return (
    <CatalogPage
      title="Produtos"
      subtitle="Estoque utilizado na resolução das ordens de serviço"
      searchPlaceholder="Nome do produto"
      createLabel="Novo produto"
      queryKey={queryKeys.products}
      fetcher={({ search, page, size }) => catalogApi.products({ search, page, size })}
      columns={columns}
      rowKey={(p) => p.id}
      renderCreate={(open, onClose) => <CreateProduct open={open} onClose={onClose} />}
    />
  );
}
