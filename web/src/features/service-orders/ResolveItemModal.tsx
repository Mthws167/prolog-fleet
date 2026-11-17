import { useMemo, useState } from 'react';
import { Controller, useFieldArray, useForm, useWatch } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Plus, Trash2 } from 'lucide-react';
import { catalogApi, serviceOrderApi } from '@/api/endpoints';
import type { Product, ServiceOrderItem } from '@/api/types';
import { Button, IconButton, Modal, SelectField, TextAreaField, TextField, useToast } from '@/design-system';
import { ProductPicker } from '@/components/Pickers';
import { applyApiErrors } from '@/lib/forms';
import { formatCurrency, formatDecimal } from '@/lib/format';
import { queryKeys } from '@/lib/queryKeys';
import { maxDecimals, numberField } from '@/lib/validation';
import styles from './ServiceOrders.module.css';

function buildSchema(products: Product[]) {
  return z
    .object({
      services: z.array(
        z.object({
          serviceTypeId: numberField(z.number(), 'Selecione o serviço'),
          description: z.string().max(255, 'Máximo de 255 caracteres').optional(),
          cost: numberField(z.number().min(0, 'Não pode ser negativo').refine((n) => maxDecimals(n, 2), 'Duas casas decimais no máximo')),
        }),
      ),
      products: z.array(
        z.object({
          productId: numberField(z.number(), 'Selecione o produto'),
          quantity: numberField(z.number().gt(0, 'Deve ser maior que zero').refine((n) => maxDecimals(n, 3), 'Três casas decimais no máximo')),
        }),
      ),
      laborCost: numberField(z.number().min(0, 'Não pode ser negativo').refine((n) => maxDecimals(n, 2), 'Duas casas decimais no máximo')),
      notes: z.string().max(1000, 'Máximo de 1000 caracteres').optional(),
    })
    .superRefine((v, ctx) => {
      // Replica a regra da API: o estoque não pode ficar negativo (somando linhas do mesmo produto).
      const totals = new Map<number, number>();
      v.products.forEach((p) => totals.set(p.productId, (totals.get(p.productId) ?? 0) + p.quantity));
      v.products.forEach((p, index) => {
        const product = products.find((x) => x.id === p.productId);
        if (product && (totals.get(p.productId) ?? 0) > product.stockQuantity) {
          ctx.addIssue({ code: 'custom', path: ['products', index, 'quantity'], message: `Estoque disponível: ${formatDecimal(product.stockQuantity)}` });
        }
      });
    });
}

type FormValues = z.output<ReturnType<typeof buildSchema>>;
type FormValuesInput = z.input<ReturnType<typeof buildSchema>>;

interface ResolveItemModalProps {
  orderId: number;
  item: ServiceOrderItem | null;
  onClose: () => void;
}

/**
 * Cada item abre com uma instância nova do formulário (key = id do item). Antes, o mesmo formulário era
 * reaproveitado entre itens com reset(): no build de produção, o serviço do item anterior ficava escondido
 * nos valores, a prévia somava esse custo e o próximo item podia não ser enviado.
 */
export function ResolveItemModal(props: ResolveItemModalProps) {
  return <ResolveItemForm key={props.item?.id ?? 'fechado'} {...props} />;
}

function ResolveItemForm({ orderId, item, onClose }: ResolveItemModalProps) {
  const open = Boolean(item);
  const toast = useToast();
  const queryClient = useQueryClient();
  const serviceTypes = useQuery({ queryKey: queryKeys.serviceTypes, queryFn: catalogApi.serviceTypes, enabled: open, staleTime: Infinity });
  // Produtos escolhidos pela busca (o formulário guarda só os ids); usados na checagem de estoque e na prévia.
  const [chosen, setChosen] = useState<Map<number, Product>>(() => new Map());
  const products = useMemo(() => [...chosen.values()], [chosen]);
  const schema = useMemo(() => buildSchema(products), [products]);

  const { register, control, handleSubmit, formState, setError } = useForm<FormValuesInput, unknown, FormValues>({
    resolver: zodResolver(schema),
    defaultValues: { services: [], products: [], laborCost: 0, notes: '' },
  });
  const services = useFieldArray({ control, name: 'services' });
  const usedProducts = useFieldArray({ control, name: 'products' });
  const watched = useWatch({ control });

  const preview = useMemo(() => {
    const servicesTotal = (watched.services ?? []).reduce((acc, s) => acc + (Number(s?.cost) || 0), 0);
    const productsTotal = (watched.products ?? []).reduce((acc, p) => {
      const product = products.find((x) => x.id === Number(p?.productId));
      return acc + (product ? product.unitCost * (Number(p?.quantity) || 0) : 0);
    }, 0);
    return servicesTotal + productsTotal + (Number(watched.laborCost) || 0);
  }, [watched, products]);

  const mutation = useMutation({
    mutationFn: (v: FormValues) =>
      serviceOrderApi.resolveItem(orderId, item!.id, {
        services: v.services.map((s) => ({ serviceTypeId: s.serviceTypeId, description: s.description?.trim() || undefined, cost: s.cost })),
        products: v.products,
        laborCost: v.laborCost,
        notes: v.notes?.trim() || undefined,
      }),
    onSuccess: (updated) => {
      queryClient.setQueryData(queryKeys.serviceOrder(orderId), updated);
      queryClient.invalidateQueries({ queryKey: queryKeys.serviceOrdersAll });
      queryClient.invalidateQueries({ queryKey: queryKeys.productsAll });
      toast.success(updated.status === 'CLOSED' ? 'Item resolvido. Todos os itens concluídos: OS fechada.' : 'Item resolvido.');
      close();
    },
    onError: (error) => toast.error(applyApiErrors(error, setError)),
  });

  // O estado do formulário é descartado ao trocar de item (ver ResolveItemModal).
  function close() {
    onClose();
  }

  const errors = formState.errors;
  return (
    <Modal
      open={open}
      onClose={close}
      busy={mutation.isPending}
      size="lg"
      title="Resolver item"
      description={item?.description}
      footer={
        <>
          <Button variant="secondary" onClick={close} disabled={mutation.isPending}>
            Cancelar
          </Button>
          <Button type="submit" form="resolve-form" loading={mutation.isPending}>
            Marcar como resolvido
          </Button>
        </>
      }
    >
      <form id="resolve-form" onSubmit={handleSubmit((v) => mutation.mutate(v))} noValidate>
        <h3 className={styles.sectionTitle}>
          Serviços realizados
          <Button variant="secondary" size="sm" icon={<Plus size={16} />} onClick={() => services.append({ serviceTypeId: '' as unknown as number, description: '', cost: '' as unknown as number })}>
            Serviço
          </Button>
        </h3>
        <div className={styles.list}>
          {services.fields.length === 0 && <p className={styles.attachmentMeta}>Nenhum serviço adicionado.</p>}
          {services.fields.map((field, index) => (
            <div key={field.id} className={styles.lineRowWide}>
              <SelectField
                label="Serviço"
                required
                placeholder="Selecione"
                options={(serviceTypes.data ?? []).map((t) => ({ value: t.id, label: t.name }))}
                error={errors.services?.[index]?.serviceTypeId?.message}
                {...register(`services.${index}.serviceTypeId` as const)}
              />
              <TextField label="Detalhe (opcional)" error={errors.services?.[index]?.description?.message} {...register(`services.${index}.description` as const)} />
              <TextField label="Custo" required type="number" step="0.01" suffix="R$" error={errors.services?.[index]?.cost?.message} {...register(`services.${index}.cost` as const)} />
              <IconButton className={styles.removeButton} label={`Remover serviço ${index + 1}`} icon={<Trash2 size={18} />} onClick={() => services.remove(index)} />
            </div>
          ))}
        </div>

        <h3 className={styles.sectionTitle}>
          Produtos do estoque
          <Button variant="secondary" size="sm" icon={<Plus size={16} />} onClick={() => usedProducts.append({ productId: '' as unknown as number, quantity: '' as unknown as number })}>
            Produto
          </Button>
        </h3>
        <div className={styles.list}>
          {usedProducts.fields.length === 0 && <p className={styles.attachmentMeta}>Nenhum produto adicionado.</p>}
          {usedProducts.fields.map((field, index) => (
            <div key={field.id} className={styles.lineRow}>
              <Controller
                control={control}
                name={`products.${index}.productId` as const}
                render={({ field: productField }) => (
                  <ProductPicker
                    label="Produto"
                    required
                    selected={chosen.get(Number(productField.value)) ?? null}
                    onSelect={(product) => {
                      if (product) setChosen((prev) => new Map(prev).set(product.id, product));
                      productField.onChange(product?.id ?? '');
                    }}
                    error={errors.products?.[index]?.productId?.message}
                  />
                )}
              />
              <TextField label="Quantidade" required type="number" step="0.001" error={errors.products?.[index]?.quantity?.message} {...register(`products.${index}.quantity` as const)} />
              <IconButton className={styles.removeButton} label={`Remover produto ${index + 1}`} icon={<Trash2 size={18} />} onClick={() => usedProducts.remove(index)} />
            </div>
          ))}
        </div>

        <h3 className={styles.sectionTitle}>Mão de obra e observações</h3>
        <div className={styles.lineRow}>
          <TextField label="Custo de mão de obra" required type="number" step="0.01" suffix="R$" error={errors.laborCost?.message} {...register('laborCost')} />
        </div>
        <div style={{ marginTop: 'var(--space-3)' }}>
          <TextAreaField label="Observações (opcional)" error={errors.notes?.message} {...register('notes')} />
        </div>

        <p className={styles.summaryBox} aria-live="polite">
          <span>Custo estimado do item</span>
          <span>{formatCurrency(preview)}</span>
        </p>
      </form>
    </Modal>
  );
}
