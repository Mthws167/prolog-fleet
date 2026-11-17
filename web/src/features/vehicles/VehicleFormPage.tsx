import { useEffect, useMemo } from 'react';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useNavigate, useParams } from 'react-router-dom';
import { vehicleApi } from '@/api/endpoints';
import type { VehicleDetails } from '@/api/types';
import { Button, Card, PageHeader, SelectField, TextField, useToast } from '@/design-system';
import { QueryState } from '@/components/QueryState';
import { applyApiErrors } from '@/lib/forms';
import { formatKm, formatPlate } from '@/lib/format';
import { toOptions, vehicleStatus } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import { CURRENT_YEAR, numberField, PLATE_REGEX } from '@/lib/validation';
import grid from '@/components/Grid.module.css';

function buildSchema(currentKm?: number) {
  return z
    .object({
      plate: z.string().trim().regex(PLATE_REGEX, 'Placa inválida. Use ABC1234 ou ABC1D23'),
      brand: z.string().trim().min(1, 'Informe a marca').max(60, 'Máximo de 60 caracteres'),
      model: z.string().trim().min(1, 'Informe o modelo').max(60, 'Máximo de 60 caracteres'),
      typeId: numberField(z.number(), 'Selecione o tipo'),
      manufactureYear: numberField(
        z.number().int('Ano inválido').min(1950, 'Ano mínimo: 1950').max(CURRENT_YEAR, `Ano máximo: ${CURRENT_YEAR}`),
      ),
      modelYear: numberField(z.number().int('Ano inválido')),
      odometerKm: numberField(z.number().int('Use apenas números inteiros').min(0, 'Não pode ser negativa').max(9_999_999, 'Valor muito alto')),
      status: z.enum(['ACTIVE', 'INACTIVE']),
    })
    .superRefine((v, ctx) => {
      if (v.modelYear < v.manufactureYear || v.modelYear > v.manufactureYear + 1) {
        ctx.addIssue({ code: 'custom', path: ['modelYear'], message: 'Deve ser o ano de fabricação ou o seguinte' });
      }
      if (currentKm !== undefined && v.odometerKm < currentKm) {
        ctx.addIssue({ code: 'custom', path: ['odometerKm'], message: `Não pode ser menor que a atual (${formatKm(currentKm)})` });
      }
    });
}

type FormValues = z.output<ReturnType<typeof buildSchema>>;
type FormValuesInput = z.input<ReturnType<typeof buildSchema>>;

export default function VehicleFormPage() {
  const { id } = useParams();
  const vehicleId = id ? Number(id) : undefined;
  const editing = vehicleId !== undefined;

  const vehicle = useQuery({ queryKey: queryKeys.vehicle(vehicleId ?? 0), queryFn: () => vehicleApi.get(vehicleId!), enabled: editing });

  return (
    <>
      <PageHeader
        title={editing ? 'Editar veículo' : 'Novo veículo'}
        subtitle={editing && vehicle.data ? formatPlate(vehicle.data.plate) : 'Preencha os dados do veículo'}
        back={editing ? { to: `/veiculos/${vehicleId}`, label: 'Voltar ao veículo' } : { to: '/veiculos', label: 'Veículos' }}
      />
      {editing ? (
        <QueryState
          isLoading={vehicle.isLoading}
          isError={vehicle.isError}
          error={vehicle.error}
          onRetry={() => vehicle.refetch()}
          notFound={{ title: 'Veículo não encontrado', backTo: '/veiculos', backLabel: 'Ver veículos' }}
        >
          {vehicle.data && <VehicleForm vehicle={vehicle.data} />}
        </QueryState>
      ) : (
        <VehicleForm />
      )}
    </>
  );
}

function VehicleForm({ vehicle }: { vehicle?: VehicleDetails }) {
  const navigate = useNavigate();
  const toast = useToast();
  const queryClient = useQueryClient();
  const types = useQuery({ queryKey: queryKeys.vehicleTypes, queryFn: vehicleApi.types, staleTime: Infinity });
  const schema = useMemo(() => buildSchema(vehicle?.odometerKm), [vehicle?.odometerKm]);
  const typeLocked = Boolean(vehicle && vehicle.mountedTires > 0);

  const initialValues = useMemo(() => (vehicle ? toFormValues(vehicle) : ({ status: 'ACTIVE' } as Partial<FormValues>)), [vehicle]);
  const { register, handleSubmit, formState, setError, reset, watch } = useForm<FormValuesInput, unknown, FormValues>({
    resolver: zodResolver(schema),
    defaultValues: initialValues,
  });

  // O <select> de tipo só consegue exibir o valor depois que as opções existem: com os tipos carregados
  // depois do veículo, o formulário é reaplicado para o campo não aparecer como "Selecione".
  const typesLoaded = Boolean(types.data);
  useEffect(() => {
    if (typesLoaded) reset(initialValues);
  }, [typesLoaded, initialValues, reset]);

  const mutation = useMutation({
    mutationFn: (values: FormValues) => {
      const { plate, ...payload } = values;
      return vehicle ? vehicleApi.update(vehicle.id, payload) : vehicleApi.create({ plate, ...payload });
    },
    onSuccess: (saved) => {
      queryClient.setQueryData(queryKeys.vehicle(saved.id), saved);
      queryClient.invalidateQueries({ queryKey: queryKeys.vehiclesAll });
      toast.success(vehicle ? 'Veículo atualizado.' : 'Veículo cadastrado.');
      navigate(`/veiculos/${saved.id}`);
    },
    onError: (error) => toast.error(applyApiErrors(error, setError)),
  });

  const selectedType = types.data?.find((t) => t.id === Number(watch('typeId')));
  const errors = formState.errors;

  return (
    <Card>
      <form onSubmit={handleSubmit((values) => mutation.mutate(values))} noValidate>
        <div className={grid.three}>
          <TextField label="Placa" required disabled={Boolean(vehicle)} placeholder="ABC1D23" autoCapitalize="characters" maxLength={8} error={errors.plate?.message} hint={vehicle ? 'A placa identifica o veículo e não pode ser alterada' : 'Padrão antigo ou Mercosul'} {...register('plate')} />
          <TextField label="Marca" required placeholder="Volkswagen" error={errors.brand?.message} {...register('brand')} />
          <TextField label="Modelo" required placeholder="VW 24.280" error={errors.model?.message} {...register('model')} />
          <SelectField
            label="Tipo"
            required
            placeholder="Selecione"
            disabled={typeLocked}
            options={(types.data ?? []).map((t) => ({ value: t.id, label: `${t.name} (${t.positions.length} pneus)` }))}
            error={errors.typeId?.message}
            hint={typeLocked ? 'Desvincule os pneus para alterar o tipo' : selectedType ? `Diagrama com ${selectedType.positions.length} posições` : undefined}
            {...register('typeId')}
          />
          <TextField label="Ano de fabricação" required type="number" inputMode="numeric" error={errors.manufactureYear?.message} {...register('manufactureYear')} />
          <TextField label="Ano modelo" required type="number" inputMode="numeric" error={errors.modelYear?.message} {...register('modelYear')} />
          <TextField label="Quilometragem" required type="number" inputMode="numeric" suffix="km" error={errors.odometerKm?.message} {...register('odometerKm')} />
          <SelectField label="Status" required options={toOptions(vehicleStatus)} error={errors.status?.message} {...register('status')} />
        </div>
        <div className={grid.formActions}>
          <Button variant="secondary" onClick={() => navigate(-1)} disabled={mutation.isPending}>
            Cancelar
          </Button>
          <Button type="submit" loading={mutation.isPending}>
            {vehicle ? 'Salvar alterações' : 'Cadastrar veículo'}
          </Button>
        </div>
      </form>
    </Card>
  );
}

function toFormValues(vehicle: VehicleDetails): Partial<FormValues> {
  return {
    plate: vehicle.plate,
    brand: vehicle.brand,
    model: vehicle.model,
    typeId: vehicle.type.id,
    manufactureYear: vehicle.manufactureYear,
    modelYear: vehicle.modelYear,
    odometerKm: vehicle.odometerKm,
    status: vehicle.status,
  };
}
