import { useEffect, useMemo } from 'react';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useNavigate, useParams } from 'react-router-dom';
import { tireApi } from '@/api/endpoints';
import type { TireDetails } from '@/api/types';
import { Button, Card, PageHeader, TextField, useToast } from '@/design-system';
import { QueryState } from '@/components/QueryState';
import { applyApiErrors } from '@/lib/forms';
import { queryKeys } from '@/lib/queryKeys';
import { FIRE_NUMBER_REGEX, maxDecimals, numberField, optionalNumberField } from '@/lib/validation';
import grid from '@/components/Grid.module.css';

const decimals = (places: number) => (n: number) => maxDecimals(n, places);

function buildSchema(editing: boolean) {
  return z.object({
    fireNumber: editing
      ? z.string().optional()
      : z.string().trim().min(1, 'Informe o número de fogo').max(20, 'Máximo de 20 caracteres').regex(FIRE_NUMBER_REGEX, 'Use apenas letras, números e hífen'),
    brand: z.string().trim().min(1, 'Informe a marca').max(60, 'Máximo de 60 caracteres'),
    width: numberField(z.number().int('Use números inteiros').min(100, 'Mínimo 100 mm').max(500, 'Máximo 500 mm')),
    aspectRatio: numberField(z.number().int('Use números inteiros').min(20, 'Mínimo 20').max(120, 'Máximo 120')),
    rim: numberField(z.number().min(10, 'Mínimo 10"').max(30, 'Máximo 30"').refine(decimals(1), 'Use no máximo uma casa decimal')),
    acquisitionCost: numberField(z.number().min(0, 'Não pode ser negativo').refine(decimals(2), 'Use no máximo duas casas decimais')),
    recommendedPressurePsi: numberField(z.number().gt(0, 'Deve ser maior que zero').max(200, 'Máximo 200 PSI').refine(decimals(1), 'Use no máximo uma casa decimal')),
    currentPressurePsi: optionalNumberField(z.number().min(0, 'Mínimo 0').max(200, 'Máximo 200 PSI')),
  });
}

type FormValues = z.output<ReturnType<typeof buildSchema>>;
type FormValuesInput = z.input<ReturnType<typeof buildSchema>>;

export default function TireFormPage() {
  const { id } = useParams();
  const tireId = id ? Number(id) : undefined;
  const editing = tireId !== undefined;
  const tire = useQuery({ queryKey: queryKeys.tire(tireId ?? 0), queryFn: () => tireApi.get(tireId!), enabled: editing });

  return (
    <>
      <PageHeader
        title={editing ? 'Editar pneu' : 'Novo pneu'}
        subtitle={editing ? tire.data?.tire.fireNumber : 'Todo pneu novo entra no estoque como disponível'}
        back={editing ? { to: `/pneus/${tireId}`, label: 'Voltar ao pneu' } : { to: '/pneus', label: 'Pneus' }}
      />
      {editing ? (
        <QueryState
          isLoading={tire.isLoading}
          isError={tire.isError}
          error={tire.error}
          onRetry={() => tire.refetch()}
          notFound={{ title: 'Pneu não encontrado', backTo: '/pneus', backLabel: 'Ver pneus' }}
        >
          {tire.data && <TireForm details={tire.data} />}
        </QueryState>
      ) : (
        <TireForm />
      )}
    </>
  );
}

function TireForm({ details }: { details?: TireDetails }) {
  const navigate = useNavigate();
  const toast = useToast();
  const queryClient = useQueryClient();
  const editing = Boolean(details);
  // A API recusa mudar a medida de um pneu aplicado (o eixo ficaria com medidas diferentes).
  const dimensionLocked = details?.tire.status === 'IN_USE';
  const dimensionHint = dimensionLocked ? 'Pneu em uso: desvincule do veículo para alterar a medida' : undefined;
  const schema = useMemo(() => buildSchema(editing), [editing]);
  const { register, handleSubmit, formState, setError, reset } = useForm<FormValuesInput, unknown, FormValues>({ resolver: zodResolver(schema) });

  useEffect(() => {
    if (details) {
      const t = details.tire;
      reset({
        fireNumber: t.fireNumber,
        brand: t.brand,
        width: t.dimension.width,
        aspectRatio: t.dimension.aspectRatio,
        rim: t.dimension.rim,
        acquisitionCost: t.acquisitionCost,
        recommendedPressurePsi: t.recommendedPressurePsi,
      });
    }
  }, [details, reset]);

  const mutation = useMutation({
    mutationFn: (v: FormValues) => {
      const payload = {
        brand: v.brand,
        width: v.width,
        aspectRatio: v.aspectRatio,
        rim: v.rim,
        acquisitionCost: v.acquisitionCost,
        recommendedPressurePsi: v.recommendedPressurePsi,
      };
      return details
        ? tireApi.update(details.tire.id, payload)
        : tireApi.create({ ...payload, fireNumber: v.fireNumber ?? '', currentPressurePsi: v.currentPressurePsi ?? null });
    },
    onSuccess: (saved) => {
      queryClient.setQueryData(queryKeys.tire(saved.tire.id), saved);
      queryClient.invalidateQueries({ queryKey: queryKeys.tiresAll });
      toast.success(details ? 'Pneu atualizado.' : 'Pneu cadastrado.');
      navigate(`/pneus/${saved.tire.id}`);
    },
    onError: (error) => toast.error(applyApiErrors(error, setError)),
  });

  const errors = formState.errors;
  return (
    <Card>
      <form onSubmit={handleSubmit((values) => mutation.mutate(values))} noValidate>
        <div className={grid.three}>
          <TextField label="Número de fogo" required={!editing} disabled={editing} placeholder="PN0041" error={errors.fireNumber?.message} hint={editing ? 'Identificador físico gravado no pneu (não pode ser alterado)' : undefined} {...register('fireNumber')} />
          <TextField label="Marca" required placeholder="Michelin" error={errors.brand?.message} {...register('brand')} />
          <TextField label="Custo de aquisição" required type="number" step="0.01" inputMode="decimal" suffix="R$" error={errors.acquisitionCost?.message} {...register('acquisitionCost')} />
          <TextField label="Largura" required type="number" inputMode="numeric" suffix="mm" placeholder="295" readOnly={dimensionLocked} hint={dimensionHint} error={errors.width?.message} {...register('width')} />
          <TextField label="Altura (perfil)" required type="number" inputMode="numeric" suffix="%" placeholder="80" readOnly={dimensionLocked} hint={dimensionHint} error={errors.aspectRatio?.message} {...register('aspectRatio')} />
          <TextField label="Aro" required type="number" step="0.5" inputMode="decimal" suffix="pol." placeholder="22.5" readOnly={dimensionLocked} hint={dimensionHint} error={errors.rim?.message} {...register('rim')} />
          <TextField label="Pressão recomendada" required type="number" step="0.1" inputMode="decimal" suffix="PSI" error={errors.recommendedPressurePsi?.message} {...register('recommendedPressurePsi')} />
          {!editing && (
            <TextField label="Pressão atual (opcional)" type="number" step="0.1" inputMode="decimal" suffix="PSI" error={errors.currentPressurePsi?.message} hint="Registra a primeira medição" {...register('currentPressurePsi')} />
          )}
        </div>
        <div className={grid.formActions}>
          <Button variant="secondary" onClick={() => navigate(-1)} disabled={mutation.isPending}>
            Cancelar
          </Button>
          <Button type="submit" loading={mutation.isPending}>
            {editing ? 'Salvar alterações' : 'Cadastrar pneu'}
          </Button>
        </div>
      </form>
    </Card>
  );
}
