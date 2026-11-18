# Spec e plano de execução

> Documento vivo. Registra o escopo, a quebra em etapas, a priorização, a modelagem inicial, os critérios de aceite e **o que mudou no caminho**.

## 1. Objetivo

Entregar o desafio "Teste Prático | Full Stack | Pleno" no caminho **Java + React** (com um segundo client em Flutter, adicionado depois):

- API REST em Java 21 / Spring Boot 4.1 (núcleo do projeto, ≥ 50% do esforço);
- Client web em React + TypeScript consumindo **todos** os endpoints;
- Harness de IA agnóstico de ferramenta (`AGENTS.md` + `docs/`).

Requisitos adicionais definidos pelo solicitante (tratados como obrigatórios):

| Origem | Item |
|---|---|
| Opcionais Parte 1 | JPA, OpenAPI/Swagger, paginação + filtros + ordenação |
| Opcionais Parte 2A | Gerenciamento de estado, design system próprio, validações no client |
| Diferenciais | Harness robusto, testes avançados (E2E), endpoints extras de OS, Docker Compose completo (API + banco + client), validações no client |
| Adicionado depois (ADR-026) | Client Flutter (Android, iOS e Web) com as mesmas funcionalidades do React; antes estava fora do escopo |
| Extra | Segurança completa da API; dados mockados carregados automaticamente ao subir via Docker |

## 2. Escopo funcional

### 2.1 Endpoints obrigatórios do teste (6)

| # | Requisito | Endpoint |
|---|---|---|
| 1 | Listar veículos sem pneus | `GET /api/v1/vehicles` |
| 2 | Consultar veículo com pneus e posições | `GET /api/v1/vehicles/{id}` |
| 3 | Inserir veículo | `POST /api/v1/vehicles` |
| 4 | Inserir pneu | `POST /api/v1/tires` |
| 5 | Vincular pneu a uma posição | `POST /api/v1/vehicles/{id}/tires` |
| 6 | Desvincular pneu | `DELETE /api/v1/vehicles/{id}/tires/{tireId}` |

### 2.2 Endpoints de Ordem de Serviço (propostos, mínimo 3)

| Endpoint | Por quê |
|---|---|
| `POST /api/v1/service-orders` | Abre a OS avulsa vinculada a um veículo, registrando km, tipo de execução (interna/externa) e os itens/problemas. |
| `GET /api/v1/service-orders` | Acompanhar OS abertas/fechadas com filtros (status, veículo, tipo de execução). |
| `GET /api/v1/service-orders/{id}` | Detalhe com itens, serviços, produtos, custos consolidados e anexos. |
| `POST /api/v1/service-orders/{id}/items` | Problemas novos encontrados durante a execução são adicionados à OS aberta. |
| `POST /api/v1/service-orders/{id}/items/{itemId}/resolution` | Resolve um item registrando serviços, produtos do estoque e mão de obra; fecha a OS automaticamente quando todos os itens estão resolvidos. |
| `POST /api/v1/service-orders/{id}/attachments` | Anexos (fotos, PDFs, vídeos) que comprovam o serviço. |
| `GET /api/v1/service-orders/{id}/attachments/{attachmentId}/content` | Download seguro do anexo. |

### 2.3 Endpoints de suporte (necessários para o fluxo funcionar)

| Endpoint | Por quê |
|---|---|
| `POST /api/v1/auth/login`, `GET /api/v1/auth/me` | Segurança: autenticação JWT. |
| `GET /api/v1/vehicle-types` | O client precisa conhecer tipos e diagramas para cadastrar veículos e escolher posições. |
| `PUT /api/v1/vehicles/{id}` | Corrigir dados, ativar/inativar, atualizar km. |
| `POST /api/v1/vehicles/{id}/tires/{tireId}/replacement` | Trocar o pneu de uma posição sem deixar o eixo com um lado a menos (o desvínculo é bloqueado nesse caso, regra P13). |
| `POST /api/v1/vehicles/{id}/photos`, `GET /api/v1/vehicles/{id}/photos/{photoId}/content` | "Fotos de registro" fazem parte do veículo. |
| `GET /api/v1/tires`, `GET /api/v1/tires/{id}`, `PUT /api/v1/tires/{id}` | Consultar estoque, escolher pneu disponível (da medida do eixo) para vincular, corrigir cadastro. |
| `PATCH /api/v1/tires/{id}/pressure` | "Pressão atual — última medição". |
| `PATCH /api/v1/tires/{id}/status` | Movimentar pneu entre disponível / em análise (recapadora) / descartado. |
| `GET/POST /api/v1/products` | Produtos do estoque usados na resolução da OS. |
| `GET /api/v1/service-types` | Catálogo de serviços realizados (troca de óleo, alinhamento...). |
| `GET/POST /api/v1/suppliers` | Fornecedor (CNPJ) da OS externa. |
| `GET/POST /api/v1/collaborators` | Responsável (mecânico, borracheiro...) da OS interna. |

## 3. Modelagem inicial

```
vehicle_type 1──N tire_position          (diagrama: eixo, dianteiro/traseiro, lado, código 3 dígitos)
vehicle_type 1──N vehicle 1──N vehicle_photo
vehicle 1──N tire_mounting N──1 tire       (histórico; ativo = removed_at IS NULL)
tire_mounting N──1 tire_position
vehicle 1──N service_order 1──N service_order_item
service_order N──1 collaborator (INTERNAL) | supplier (EXTERNAL)
service_order_item 1──N item_service N──1 service_type
service_order_item 1──N item_product N──1 product
service_order 1──N service_order_attachment
app_user (autenticação)
```

Código de posição (convenção do documento do teste): `EIXO + LADO + ÍNDICE` — ex.: `111` = eixo 1, lado esquerdo, externo; `222` = eixo 2, lado direito, interno.

## 4. Quebra em etapas e priorização

| Etapa | Entrega | Critério de aceite |
|---|---|---|
| E0 | Leitura do desafio + identidade visual (Figma) | Paleta, tipografia e padrões extraídos |
| E1 | Spec (este documento) | Escopo e endpoints definidos |
| E2 | API: domínio + casos de uso | Regras de negócio cobertas por testes de unidade |
| E3 | API: persistência (PostgreSQL + Flyway + seed) | `ddl-auto=validate` passa; seed carrega |
| E4 | API: web + segurança + OpenAPI | Testes de integração dos endpoints passam com PostgreSQL real |
| E5 | Client: design system + infraestrutura (rotas, estado, http) | Componentes testados |
| E6 | Client: páginas cobrindo todos os endpoints | Testes de integração com MSW passam |
| E7 | E2E (Playwright) contra API real | Fluxos principais passam ponta a ponta |
| E8 | Docker Compose (db + api + web), CI, harness | `docker compose up` sobe tudo com dados |
| E9 | README e docs do harness | Documentação coerente com o código |

Prioridade: API (E2–E4) > client (E5–E7) > infraestrutura e documentação (E8–E9). Cada etapa só avança após validação (build + testes).

## 5. Regras de negócio (resumo — detalhes em `business-rules.md`)

Todas as regras vivem na API; o client apenas replica validações de formato para UX.

## 6. Status das etapas

| Etapa | Status | Evidência |
|---|---|---|
| E0–E1 | Concluída | Este documento; tokens em `web/src/styles/tokens.css` |
| E2–E4 | Concluída | `mvn verify`: 106 testes (76 unitários + 30 integração), cobertura ≈ 94% instruções |
| E5–E6 | Concluída | Vitest: 42 testes (componentes + integração MSW); lint e tipos sem avisos; `npm audit` sem vulnerabilidades nas dependências de produção |
| E7 | Concluída | Playwright: 7 cenários (desktop + mobile) contra a API real |
| E8 | Concluída | `docker compose up -d --build` sobe db, api e web saudáveis com o seed; E2E 7/7 contra a stack Docker (`E2E_BASE_URL=http://localhost:3000`). A CI repete o mesmo fluxo |
| E9 | Concluída | README e harness |
| E10 | Concluída | Client Flutter (`mobile/`): `flutter analyze` sem avisos, 24 testes, build Web no Docker (`:3001`) validado no Chrome e E2E completo (5 blocos, todos os caminhos do client) no emulador Android contra a API real |

## 7. Mudanças de plano

| Data | Mudança | Motivo |
|---|---|---|
| 2026-11-16 | Testes de integração usam PostgreSQL embarcado (zonky) em vez de Testcontainers | O ambiente de desenvolvimento não tinha Docker; zonky roda um PostgreSQL real sem Docker e funciona igual em CI. |
| 2026-11-16 | Execução local sem Docker via `mvn spring-boot:test-run` (PostgreSQL embarcado) | Mesmo motivo; permite rodar E2E e validar o client sem Docker. |
| 2026-11-16 | Revisão pós-entrega: mensagens de validação fixas em PT-BR, seletores com busca no servidor (`Combobox`) no lugar de `<select>` limitado a 100 registros, atualização de dependências vulneráveis (React Router 7, Zod 4, Vite 6, Vitest 4) e Spring Boot 3.4 → 4.1, Dependabot + auditoria na CI | Testes exploratórios mostraram mensagens em inglês e o risco de registros inalcançáveis; `npm audit` e o fim do suporte do Boot 3.x exigiam atualização |
| 2026-11-16 | Nova regra: pneus do mesmo eixo com a mesma medida; modal de vínculo filtra pela medida do eixo; medida de pneu em uso bloqueada (ADR-021) | Requisito do solicitante após a entrega |
| 2026-11-17 | Varredura de bugs: healthcheck do web (IPv6), bloqueio da OS ao alterar itens (ADR-022), senha do admin sincronizada com o ambiente, Dependabot sem saltos major de bibliotecas | Achados provados por teste, log da CI do GitHub ou reprodução |
| 2026-11-17 | Validação manual no Chrome contra o Docker; correção do modal de resolução de item (formulário remontado por item) e cenário E2E reordenado para cobrir o caso | Bug encontrado na validação, reproduzido só no navegador real |
| 2026-11-17 | Acabamento para a entrega: Node 24 LTS e actions atuais na CI/Docker, PRs do Dependabot triados, README com selo, capturas e tour, busca sem acento (ADR-023), erros no Swagger e `sort` inválido → 400, cabeçalhos numa fonte só (ADR-024), testes do client para pneus e cadastros | Avaliação das melhorias de maior impacto para quem avalia o repositório |
| 2026-11-17 | Regra dos lados do eixo com a mesma quantidade de pneus e substituição de pneu (ADR-025); validação completa pelo Swagger e pelo Chrome, com códigos de 404 por recurso | Pedidos do solicitante |
| 2026-11-17 | Client Flutter com todas as funcionalidades do React (ADR-026) | O diferencial "3 stacks" estava em aberto; pedido do solicitante |
