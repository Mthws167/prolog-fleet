# Domínio e glossário

Use estes termos (PT-BR na UI/docs; o identificador em inglês aparece entre parênteses) para que agentes e pessoas falem a mesma língua.

## Glossário

| Termo | Código | Definição |
|---|---|---|
| Veículo | `Vehicle` | Unidade da frota identificada pela **placa**. Tem marca, modelo, tipo, ano de fabricação/modelo, quilometragem, status e fotos. |
| Placa | `Plate` | Identificador único do veículo. Padrão antigo `ABC1234` ou Mercosul `ABC1D23`; normalizada sem hífen e em maiúsculas. |
| Tipo de veículo | `VehicleType` | Classificação (Truck, Toco, Carreta, Van, Ônibus) que define o **diagrama de pneus**. |
| Diagrama de pneus | `VehicleType.positions` | Layout de posições por eixo (dianteiro/traseiro) e lado do tipo de veículo. |
| Posição | `TirePosition` | Lugar físico de um pneu no diagrama. Código `EIXO + LADO + ÍNDICE`: lado `1` = esquerdo, `2` = direito; índice `1` = externo, `2` = interno (rodado duplo). Ex.: `111`, `212`, `322`. |
| Eixo dianteiro/traseiro | `AxleType.FRONT/REAR` | Classificação do eixo. Carreta só tem eixos traseiros. |
| Quilometragem (odômetro) | `odometerKm` | Leitura acumulada do odômetro; nunca diminui. |
| Status do veículo | `VehicleStatus` | `ACTIVE` (ativo) ou `INACTIVE` (inativo). |
| Pneu | `Tire` | Item rastreado individualmente pelo **número de fogo**. |
| Número de fogo | `fireNumber` | Identificador físico único gravado no pneu (letras, números e hífen). |
| Dimensão | `TireDimension` | Largura (mm) × altura (% da largura) × aro (pol.), ex.: `295/80 R22.5`. |
| Status do pneu | `TireStatus` | `IN_USE` (aplicado), `AVAILABLE` (estoque), `UNDER_ANALYSIS` (em análise/recapadora), `DISCARDED` (descartado, final). |
| Pressão | `currentPressurePsi` / `recommendedPressurePsi` | Última medição (PSI, com data) e pressão recomendada. |
| Vínculo / aplicação | `TireMounting` | Registro de um pneu em uma posição de um veículo, com data de aplicação e remoção (histórico). Ativo = sem data de remoção. |
| Ordem de Serviço Avulsa (OS) | `ServiceOrder` | OS criada manualmente para um único veículo, fora de rotina programada. |
| Execução interna/externa | `ExecutionType` | `INTERNAL`: resolvida no pátio, com **responsável** (colaborador). `EXTERNAL`: resolvida por **fornecedor** (CNPJ). |
| Responsável / colaborador | `Collaborator` | Pessoa da empresa (mecânico, borracheiro, pintor, eletricista, outro). |
| Fornecedor | `Supplier` | Empresa externa identificada por CNPJ válido. |
| Item / problema | `ServiceOrderItem` | Problema a resolver na OS, com descrição, prioridade (`LOW/MEDIUM/HIGH`) e status `PENDING`/`RESOLVED`. |
| Resolução | `ItemResolution` | Registro ao resolver um item: serviços, produtos, mão de obra e observações. |
| Serviço realizado | `PerformedService` | Serviço do catálogo (`ServiceType`: troca de óleo, alinhamento...) com descrição e custo. |
| Produto | `Product` | Item do estoque (filtro, fluido...) com unidade, custo unitário e quantidade em estoque. |
| Produto utilizado | `UsedProduct` | Quantidade de um produto consumida no item, com custo unitário **congelado** no momento do uso. |
| Custos | `CostSummary` | Produtos + serviços + mão de obra = total; por item e consolidado na OS. |
| Anexo | `ServiceOrderAttachment` | Foto, PDF ou vídeo ligado à OS (opcionalmente a um item). |

## Modelo

```
VEÍCULO (placa) ──tipo──► TIPO DE VEÍCULO ──► POSIÇÕES (diagrama)
   │                                              ▲
   ├── N VÍNCULOS ──► PNEU (número de fogo)       │ cada vínculo ocupa uma posição
   │       (ativo ou histórico) ──────────────────┘
   ├── N FOTOS
   └── N ORDENS DE SERVIÇO
           ├── execução: INTERNA (colaborador) | EXTERNA (fornecedor)
           ├── km na abertura
           ├── N ITENS (PENDENTE → RESOLVIDO)
           │      ├── N serviços realizados (catálogo + custo)
           │      ├── N produtos utilizados (estoque + custo congelado)
           │      └── mão de obra
           ├── custos consolidados
           └── N anexos
```

## Ciclo de vida

**Pneu**
```
            cadastro
               │
               ▼
          DISPONÍVEL ◄──────────────┐
          │      ▲  ▲               │ desvincular (destino)
 vincular │      │  └─ movimentar ──┤
          ▼      │                  │
        EM USO ──┴──────────────────┘
          │ desvincular (destino)        EM ANÁLISE ◄─► DISPONÍVEL (movimentar)
          ▼                              EM ANÁLISE / DISPONÍVEL ─► DESCARTADO (final)
   EM ANÁLISE / DESCARTADO
```

**OS**
```
ABERTA ──(adicionar itens / resolver itens)──► todos RESOLVIDOS ──► FECHADA (automático)
```
