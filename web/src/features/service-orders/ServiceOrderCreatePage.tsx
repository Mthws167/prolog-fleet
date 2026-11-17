import { useEffect, useMemo, useState } from 'react';
import { Controller, useFieldArray, useForm, useWatch } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { Plus, Trash2 } from 'lucide-react';
import { serviceOrderApi, vehicleApi } from '@/api/endpoints';
import type { Collaborator, Supplier, VehicleSummary } from '@/api/types';
import { Button, Card, IconButton, PageHeader, SelectField, TextAreaField, TextField, useToast } from '@/design-system';
import { CollaboratorPicker, SupplierPicker, VehiclePicker } from '@/components/Pickers';
import { applyApiErrors } from '@/lib/forms';
import { formatKm } from '@/lib/format';
import { priority, toOptions } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import { numberField } from '@/lib/validation';
import grid from '@/components/Grid.module.css';
import styles from './ServiceOrders.module.css';

function buildSchema(vehicle: VehicleSummary | null) {
  return z
    .object({
      vehicleId: numberField(z.number(), 'Selecione o veículo'),
      odometerKm: numberField(z.number().int('Use números inteiros').min(0, 'Não pode ser negativa').max(9_999_999, 'Valor muito alto')),
      executionType: z.enum(['INTERNAL', 'EXTERNAL']),
      collaboratorId: z.number().optional(),
      supplierId: z.number().optional(),
      description: z.string().max(1000, 'Máximo de 1000 caracteres').optional(),
      items: z
        .array(
          z.object({
            description: z.string().trim().min(1, 'Descreva o problema').max(500, 'Máximo de 500 caracteres'),
            priority: z.enum(['LOW', 'MEDIUM', 'HIGH']),
          }),
        )
        .min(1, 'Informe pelo menos um item')
        .max(50, 'Máximo de 50 itens'),
    })
    .superRefine((v, ctx) => {
      if (v.executionType === 'INTERNAL' && !v.collaboratorId) {
        ctx.addIssue({ code: 'custom', path: ['collaboratorId'], message: 'Selecione o responsável' });
      }
      if (v.executionType === 'EXTERNAL' && !v.supplierId) {
        ctx.addIssue({ code: 'custom', path: ['supplierId'], message: 'Selecione o fornecedor' });
      }
      if (vehicle && vehicle.id === v.vehicleId && v.odometerKm < vehicle.odometerKm) {
        ctx.addIssue({ code: 'custom', path: ['odometerKm'], message: `Não pode ser menor que a atual (${formatKm(vehicle.odometerKm)})` });
      }
    });
}

type FormValues = z.output<ReturnType<typeof buildSchema>>;
type FormValuesInput = z.input<ReturnType<typeof buildSchema>>;

export default function ServiceOrderCreatePage() {
  const navigate = useNavigate();
  const toast = useToast();
  const queryClient = useQueryClient();
  const [searchParams] = useSearchParams();
  const preselectedId = Number(searchParams.get('vehicleId')) || undefined;

  // Objetos escolhidos nos seletores (o formulário guarda só os ids).
  const [vehicle, setVehicle] = useState<VehicleSummary | null>(null);
  const [collaborator, setCollaborator] = useState<Collaborator | null>(null);
  const [supplier, setSupplier] = useState<Supplier | null>(null);

  const schema = useMemo(() => buildSchema(vehicle), [vehicle]);
  const { register, control, handleSubmit, formState, setError, setValue, getValues } = useForm<FormValuesInput, unknown, FormValues>({
    resolver: zodResolver(schema),
    defaultValues: { executionType: 'INTERNAL', items: [{ description: '', priority: 'MEDIUM' }] },
  });
  const items = useFieldArray({ control, name: 'items' });
  const executionType = useWatch({ control, name: 'executionType' });

  // Veículo vindo da tela de detalhe (?vehicleId=): carrega para preencher o seletor.
  const preselected = useQuery({
    queryKey: queryKeys.vehicle(preselectedId ?? 0),
    queryFn: () => vehicleApi.get(preselectedId!),
    enabled: Boolean(preselectedId),
  });
  useEffect(() => {
    if (preselected.data && !getValues('vehicleId')) selectVehicle(preselected.data);
    // eslint-disable-next-line react-hooks/exhaustive-deps -- executa apenas quando o veículo pré-selecionado chega
  }, [preselected.data]);

  function selectVehicle(next: VehicleSummary | null) {
    setVehicle(next);
    setValue('vehicleId', next?.id, { shouldValidate: formState.isSubmitted });
    // Sugere a km atual do veículo (o usuário informa a leitura real do odômetro).
    if (next) setValue('odometerKm', next.odometerKm);
  }

  const mutation = useMutation({
    mutationFn: (v: FormValues) =>
      serviceOrderApi.open({
        vehicleId: v.vehicleId,
        odometerKm: v.odometerKm,
        executionType: v.executionType,
        collaboratorId: v.executionType === 'INTERNAL' ? (v.collaboratorId ?? null) : null,
        supplierId: v.executionType === 'EXTERNAL' ? (v.supplierId ?? null) : null,
        description: v.description?.trim() || undefined,
        items: v.items,
      }),
    onSuccess: (order) => {
      queryClient.invalidateQueries({ queryKey: queryKeys.serviceOrdersAll });
      queryClient.invalidateQueries({ queryKey: queryKeys.vehiclesAll });
      toast.success(`OS #${order.id} aberta.`);
      navigate(`/ordens-servico/${order.id}`);
    },
    onError: (error) => toast.error(applyApiErrors(error, setError)),
  });

  const errors = formState.errors;

  return (
    <>
      <PageHeader title="Abrir ordem de serviço" subtitle="OS avulsa para um problema identificado fora da rotina" back={{ to: '/ordens-servico', label: 'Ordens de serviço' }} />
      <form onSubmit={handleSubmit((v) => mutation.mutate(v))} noValidate className={grid.stack}>
        <Card title="Veículo e execução">
          <div className={grid.two}>
            <Controller
              control={control}
              name="vehicleId"
              render={() => (
                <VehiclePicker
                  label="Veículo"
                  required
                  selected={vehicle}
                  onSelect={selectVehicle}
                  error={errors.vehicleId?.message}
                  hint={preselected.isLoading ? 'Carregando veículo...' : undefined}
                />
              )}
            />
            <TextField
              label="Quilometragem na abertura"
              required
              type="number"
              inputMode="numeric"
              suffix="km"
              error={errors.odometerKm?.message}
              hint={vehicle ? `Atual do veículo: ${formatKm(vehicle.odometerKm)}` : undefined}
              {...register('odometerKm')}
            />
            <div>
              <span className={styles.fieldLabel} id="execution-label">
                Tipo de execução *
              </span>
              <fieldset className={styles.segmented} aria-labelledby="execution-label">
                <label>
                  <input type="radio" value="INTERNAL" {...register('executionType')} />
                  Interna (pátio)
                </label>
                <label>
                  <input type="radio" value="EXTERNAL" {...register('executionType')} />
                  Externa (fornecedor)
                </label>
              </fieldset>
            </div>
            {executionType === 'INTERNAL' ? (
              <Controller
                key="collaborator"
                control={control}
                name="collaboratorId"
                render={({ field }) => (
                  <CollaboratorPicker
                    label="Responsável"
                    required
                    selected={collaborator}
                    onSelect={(c) => {
                      setCollaborator(c);
                      field.onChange(c?.id);
                    }}
                    error={errors.collaboratorId?.message}
                  />
                )}
              />
            ) : (
              <Controller
                key="supplier"
                control={control}
                name="supplierId"
                render={({ field }) => (
                  <SupplierPicker
                    label="Fornecedor"
                    required
                    selected={supplier}
                    onSelect={(s) => {
                      setSupplier(s);
                      field.onChange(s?.id);
                    }}
                    error={errors.supplierId?.message}
                  />
                )}
              />
            )}
            <TextAreaField label="Descrição geral (opcional)" containerClassName={grid.full} error={errors.description?.message} {...register('description')} />
          </div>
        </Card>

        <Card
          title="Itens / problemas"
          subtitle="Cada item será resolvido individualmente; a OS fecha quando todos estiverem resolvidos"
          actions={
            <Button variant="secondary" size="sm" icon={<Plus size={16} />} onClick={() => items.append({ description: '', priority: 'MEDIUM' })} disabled={items.fields.length >= 50}>
              Adicionar item
            </Button>
          }
        >
          <div className={styles.list}>
            {items.fields.map((field, index) => (
              <div key={field.id} className={styles.itemRow}>
                <TextField label={`Item ${index + 1}`} required placeholder="Ex.: Ruído no freio dianteiro" error={errors.items?.[index]?.description?.message} {...register(`items.${index}.description` as const)} />
                <SelectField label="Prioridade" options={toOptions(priority)} {...register(`items.${index}.priority` as const)} />
                <IconButton className={styles.removeButton} label={`Remover item ${index + 1}`} icon={<Trash2 size={18} />} onClick={() => items.remove(index)} disabled={items.fields.length === 1} />
              </div>
            ))}
            {errors.items?.root?.message && <p role="alert">{errors.items.root.message}</p>}
          </div>
        </Card>

        <div className={grid.formActions}>
          <Button variant="secondary" onClick={() => navigate(-1)} disabled={mutation.isPending}>
            Cancelar
          </Button>
          <Button type="submit" loading={mutation.isPending}>
            Abrir OS
          </Button>
        </div>
      </form>
    </>
  );
}
