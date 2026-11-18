# Regras de negócio (invariantes verificáveis)

Cada regra indica **onde é garantida** (D = domínio, B = banco, C = replicada nos clients React e Flutter para UX) e **qual teste a verifica**.
Origem: **T** = enunciado do teste; **I** = interpretação documentada em `decisions.md` (ADR-012); **S** = requisito definido pelo solicitante após a entrega (ADR-021).

## Veículo

| ID | Regra | Origem | Onde | Teste |
|---|---|---|---|---|
| V1 | A placa é única e segue `ABC1234` ou `ABC1D23` (normalizada). | T (identificador único) | D `Plate`, B `uk_vehicle_plate`/`ck_vehicle_plate`, C | `VehicleTest`, `VehicleApiTest.createsVehicle...` |
| V2 | A placa não muda após o cadastro. | I | D (sem setter), contrato `UpdateVehicleRequest` | `VehicleApiTest.updateRejects...` |
| V3 | Ano modelo = ano de fabricação ou o ano seguinte; fabricação entre 1950 e o ano atual. | I | D, B `ck_vehicle_years`, C | `VehicleTest.modelYear...`, `vehicles.test.tsx` |
| V4 | Quilometragem ≥ 0 e **nunca diminui** (odômetro acumulado). | T ("leitura acumulada") | D `Vehicle.registerOdometer`, B `ck_vehicle_odometer`, C | `VehicleTest.odometerNeverDecreases`, `ServiceOrderApiTest.validates...` |
| V5 | O tipo (diagrama) só pode mudar se não houver pneus aplicados. | I (posições deixariam de existir) | D `Vehicle.update` | `VehicleTest.typeCannotChange...` |
| V6 | Listagem de veículos não retorna pneus; consulta individual retorna pneus e posições. | T | Contrato (`VehicleSummaryResponse` × `VehicleDetailsResponse`) | `VehicleApiTest.lists...`, `getsVehicleWithTires...` |

## Pneu e vínculo

| ID | Regra | Origem | Onde | Teste |
|---|---|---|---|---|
| P1 | Número de fogo é único (letras, números, hífen) e imutável. | T | D, B `uk_tire_fire_number` | `TireTest`, `TireApiTest.createsTire...` |
| P2 | Pneu novo entra como **disponível**; "em uso" só por vínculo. | I | D `Tire.register`, `changeStatus` | `TireTest.newTireStartsAvailable...`, `manualStatusChange...` |
| P3 | **Um veículo não pode ter dois pneus na mesma posição.** | T | D/aplicação `TireMountingService`, B índice único parcial `uk_tire_mounting_active_position` | `TireMountingServiceTest.rejectsOccupiedPosition`, `VehicleApiTest.mounts...`, `databaseForbidsTwoActiveTires...` |
| P4 | A posição deve existir no diagrama do tipo do veículo. | T | D `VehicleType.requirePosition` | `VehicleTest.positionMustExistInDiagram`, `VehicleApiTest.mounts...` |
| P5 | Só pneu **disponível** pode ser vinculado; um pneu só fica em um lugar por vez. | T (status) | D `Tire.markMounted`, B `uk_tire_mounting_active_tire` | `TireTest.onlyAvailableTireCanBeMounted`, `VehicleApiTest.mounts...` |
| P6 | Ao desvincular, o pneu vai para disponível (padrão), em análise ou descartado; o vínculo vira histórico. | I | D `Tire.markUnmounted`, `TireMounting.unmount` | `TireMountingServiceTest.unmountCloses...`, `VehicleApiTest.mounts...` |
| P7 | Só desvincula pneu que está naquele veículo. | T | Aplicação | `TireMountingServiceTest.unmountRequiresTireOnThatVehicle` |
| P8 | Descartado é estado final (não muda status, cadastro nem pressão). | I | D `Tire.ensureNotDiscarded` | `TireTest.discardedIsFinal`, `TireApiTest.registersPressure...` |
| P9 | Pressão entre 0 e 200 PSI; recomendada > 0; medição guarda data. | I (faixa física) | D, B `ck_tire_*_pressure`, C | `TireTest.pressureMustBeWithinRange...` |
| P10 | Dimensão: largura 100–500 mm, altura 20–120 %, aro 10–30" (1 casa decimal). | I (faixa física) | D `TireDimension`, B, C | `TireTest.dimensionValidatesRanges` |
| P11 | **Pneus do mesmo eixo têm a mesma medida** (largura, altura e aro). Ao vincular, se o eixo já tem pneu, só entra pneu da mesma medida; o client lista apenas essas opções. | S | D `Tire.requireSameDimensionOnAxle` via `TireMountingService.mount`, C (filtro `width`/`aspectRatio`/`rim` em `GET /tires`) | `TireTest.tiresOnSameAxleMustShareDimension`, `TireMountingServiceTest.rejectsTireWithDifferent...`, `otherAxlesDoNotRestrict...`, `VehicleApiTest.mounts...`, `vehicles.test.tsx`, E2E |
| P12 | A medida de um pneu **em uso** não pode ser alterada (protege P11); desvincule ou substitua antes de corrigir. | S | D `Tire.updateRegistration`, C (campos somente leitura) | `TireTest.dimensionOfTireInUseCannotChange`, `TireApiTest.updatesRegistration...` |
| P13 | **Os dois lados de um eixo têm a mesma quantidade de pneus** (rodado simples: um de cada lado; duplo: a mesma quantidade em cada lado). Vincular é livre, um lado por vez; por isso a regra vale no desvínculo, que nunca pode deixar o eixo mais desbalanceado do que estava (422 `AXLE_UNBALANCED`). O client desabilita o desvínculo nesses casos e indica a substituição. | S | D `AxleBalance.requireUnmountKeepsBalance` via `TireMountingService.unmount`, C `unmountUnbalancesAxle` | `AxleBalanceTest`, `TireMountingServiceTest.unmountCannotLeaveOneSide...`, `VehicleApiTest.unmountCannotLeaveOneSide...`, `vehicles.test.tsx` |
| P14 | **Substituir pneu** troca o pneu de uma posição por outro numa única operação, sem alterar a contagem do eixo: o atual sai para o destino escolhido (como em P6) e o novo segue P5 e P11 (a medida é comparada com os demais pneus do eixo). | S | Aplicação `TireMountingService.replace`, B (o vínculo antigo é encerrado antes do novo, respeitando `uk_tire_mounting_active_position`) | `TireMountingServiceTest.replace...`, `VehicleApiTest.replacesTire...`, `vehicles.test.tsx` |

## Ordem de Serviço Avulsa

| ID | Regra | Origem | Onde | Teste |
|---|---|---|---|---|
| O1 | A OS é vinculada a **um** veículo existente. | T | D, B FK | `ServiceOrderApiTest.validates...` (404) |
| O2 | Registra a km do veículo na abertura; a km não pode ser menor que a atual e passa a ser a km do veículo. | T + V4 | Aplicação `ServiceOrderService.open` | `ServiceOrderServiceTest.openingRejects...`, `ServiceOrderApiTest.opensInternal...` |
| O3 | Interna exige responsável e não tem fornecedor; externa exige fornecedor (CNPJ) e não tem responsável. | T | D `validateExecutor`, B `ck_service_order_execution`, C | `ServiceOrderTest.internal.../external...` |
| O4 | A OS tem pelo menos um item; cada item tem descrição e prioridade e nasce **pendente**. | T | D, C | `ServiceOrderTest.orderNeedsAtLeastOneItem...` |
| O5 | Itens só podem ser adicionados/resolvidos com a OS aberta; um item é resolvido uma única vez. | T (ciclo de vida) | D `ensureOpen`, `ServiceOrderItem.resolve`; aplicação: OS bloqueada durante a alteração (ADR-022) | `ServiceOrderTest.itemCannotBeResolvedTwice`, `closedOrderCannotBeChanged`, `ServiceOrderConcurrencyTest.sameItemResolvedAtTheSameTime...` |
| O6 | **Quando todos os itens estão resolvidos, a OS fecha automaticamente** (com data de fechamento). | T | D `ServiceOrder.resolveItem`, B `ck_service_order_closed`; aplicação: OS bloqueada durante a resolução (ADR-022) | `ServiceOrderTest.closesAutomatically...`, `ServiceOrderApiTest.resolvingAllItems...`, `ServiceOrderConcurrencyTest.lastItemsResolvedAtTheSameTime...`, E2E |
| O7 | Produtos usados saem do estoque; o estoque nunca fica negativo; falha desfaz tudo (transação). | T ("a partir do estoque") | D `Product.consume`, B `ck_product_stock`, C | `CatalogDomainTest.stockCannotGoNegative`, `ServiceOrderApiTest.insufficientStockRollsBack...` |
| O8 | O custo unitário do produto é congelado no uso. | I | D `UsedProduct` | `ServiceOrderServiceTest.resolvingConsumesStock...` |
| O9 | Custos: produtos (Σ qtd × custo unit.) + serviços (Σ custo) + mão de obra = total, por item e na OS; valores ≥ 0. | T | D `CostSummary`, B CHECKs, C (prévia) | `ServiceOrderTest.costsAreDetailed...` |
| O10 | Anexos: JPEG, PNG, WEBP, PDF, MP4 ou MOV (validados pelo conteúdo), até 25 MB; permitidos mesmo com a OS fechada (comprovação). Fotos de veículo: imagens até 5 MB. | T + I | Aplicação `FileTypeDetector`, C (pré-checagem) | `FileTypeDetectorTest`, `VehicleApiTest.uploads...`, `ServiceOrderApiTest.adds...` |

## Cadastros de apoio

| ID | Regra | Origem | Onde | Teste |
|---|---|---|---|---|
| C1 | Fornecedor tem CNPJ válido (dígitos verificadores) e único. | T (CNPJ) | D `Cnpj`, B `uk_supplier_cnpj`, C | `CatalogDomainTest`, `SecurityAndCatalogApiTest.catalogEndpoints` |
| C2 | Nome de produto é único (sem diferenciar maiúsculas). | I | Aplicação, B `uk_product_name` | `SecurityAndCatalogApiTest.catalogEndpoints` |
