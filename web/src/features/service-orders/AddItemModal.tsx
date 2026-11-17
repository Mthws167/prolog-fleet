import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { serviceOrderApi } from '@/api/endpoints';
import { Button, Modal, SelectField, TextField, useToast } from '@/design-system';
import { applyApiErrors } from '@/lib/forms';
import { priority, toOptions } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import grid from '@/components/Grid.module.css';

const schema = z.object({
  description: z.string().trim().min(1, 'Descreva o problema').max(500, 'Máximo de 500 caracteres'),
  priority: z.enum(['LOW', 'MEDIUM', 'HIGH']),
});
type FormValues = z.output<typeof schema>;
type FormValuesInput = z.input<typeof schema>;

export function AddItemModal({ open, orderId, onClose }: { open: boolean; orderId: number; onClose: () => void }) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const { register, handleSubmit, formState, setError, reset } = useForm<FormValuesInput, unknown, FormValues>({ resolver: zodResolver(schema), defaultValues: { priority: 'MEDIUM' } });
  const mutation = useMutation({
    mutationFn: (v: FormValues) => serviceOrderApi.addItem(orderId, v),
    onSuccess: (updated) => {
      queryClient.setQueryData(queryKeys.serviceOrder(orderId), updated);
      queryClient.invalidateQueries({ queryKey: queryKeys.serviceOrdersAll });
      toast.success('Item adicionado.');
      close();
    },
    onError: (error) => toast.error(applyApiErrors(error, setError)),
  });
  function close() {
    reset({ description: '', priority: 'MEDIUM' });
    onClose();
  }
  return (
    <Modal
      open={open}
      onClose={close}
      busy={mutation.isPending}
      title="Adicionar item"
      description="Novo problema identificado durante a execução da OS."
      footer={
        <>
          <Button variant="secondary" onClick={close} disabled={mutation.isPending}>
            Cancelar
          </Button>
          <Button type="submit" form="add-item-form" loading={mutation.isPending}>
            Adicionar
          </Button>
        </>
      }
    >
      <form id="add-item-form" className={grid.stack} onSubmit={handleSubmit((v) => mutation.mutate(v))} noValidate>
        <TextField label="Descrição" required error={formState.errors.description?.message} data-autofocus {...register('description')} />
        <SelectField label="Prioridade" options={toOptions(priority)} {...register('priority')} />
      </form>
    </Modal>
  );
}
