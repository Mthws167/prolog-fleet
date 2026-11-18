# AGENTS.md — porta de entrada para agentes de IA

> Fonte única de verdade para qualquer agente (Claude Code, Codex, Cursor, Copilot, Gemini...).
> Arquivos específicos de ferramenta (`CLAUDE.md`, `.github/copilot-instructions.md`, `GEMINI.md`) apenas apontam para cá.
> Leia este arquivo inteiro antes de alterar qualquer coisa. Quando o código e este arquivo divergirem, **o código vence**: corrija o documento no mesmo commit.

## 1. Visão geral

Gestão de frota (desafio Prolog, caminho **Java + React**, com um segundo client em **Flutter**):

| Stack | Pasta | Tecnologias |
|---|---|---|
| API REST | `api/` | Java 21, Spring Boot 4.1 (Spring 7, Jackson 3), Spring Data JPA, PostgreSQL 16, Flyway, Spring Security (JWT HS256), springdoc-openapi |
| Client web | `web/` | React 18, TypeScript 5 (strict), Vite 6, React Router 7, TanStack Query 5, Zustand 5, React Hook Form + Zod 4, CSS Modules (design system próprio) |
| Client mobile | `mobile/` | Flutter 3.47.9 (Dart 3.13), Riverpod 3 (MVVM), go_router, Dio; alvos Android, iOS e Web |
| Infra | raiz | Docker Compose (db + api + web/nginx + mobile-web/nginx), GitHub Actions |

Domínio: **veículos**, **pneus** (vinculados a posições do diagrama do tipo de veículo) e **Ordens de Serviço Avulsas** (itens, serviços, produtos do estoque, custos, anexos; fecha sozinha quando todos os itens são resolvidos). Detalhes em [`docs/domain.md`](docs/domain.md).

## 2. Estrutura

```
api/src/main/java/com/prolog/fleet/
  domain/          Regras de negócio em Java puro (entidades, value objects, portas de repositório). SEM Spring/JPA.
  application/     Casos de uso (@Service + @Transactional). Orquestra domínio e portas. Sem HTTP nem JPA.
  infrastructure/  Adapters: persistence (entidades JPA + Spring Data + mapeamento), security (JWT, BCrypt, rate limit), storage (arquivos), config.
  web/             Controllers REST, DTOs (records com Bean Validation), GlobalExceptionHandler (RFC 7807).
api/src/main/resources/db/migration   Schema + dados de referência (sempre aplicados)
api/src/main/resources/db/seed        Dados mockados (aplicados por padrão; desligáveis via FLYWAY_LOCATIONS)
api/src/test/java/...                 Unitários (domain/application) e integração (web/*ApiTest com PostgreSQL embarcado)

web/src/
  api/             Cliente HTTP (axios), tipos da API, um módulo por recurso (endpoints.ts)
  design-system/   Componentes visuais reutilizáveis + tokens (identidade Prolog). Sem regra de negócio.
  components/      Composição de UI compartilhada pelas features (QueryState, FilterBar, StatusBadge)
  features/<ctx>/  Telas por contexto: auth, dashboard, vehicles, tires, service-orders, catalog
  layout/          AppLayout (menu lateral/gaveta), erros de rota
  lib/             format, labels (enum → PT-BR), validation (Zod helpers), queryKeys, forms
  store/           Zustand (sessão)
  test/            MSW (handlers + banco em memória), helpers de render
web/e2e/           Playwright (desktop + mobile) contra a stack real

mobile/lib/
  core/            api (Dio, modelos, endpoints, ApiError), providers de consulta (cache), sessão, format, labels, validation, axle_rules
  design_system/   Tokens e componentes (mesma identidade do React): AsyncView, DataList, SearchPickerField, modais, campos
  app/             Rotas (go_router, mesmas do React), AppShell (barra lateral/gaveta)
  features/<ctx>/  Telas (views) + ViewModels de ação por contexto: auth, dashboard, vehicles, tires, service_orders, catalog
mobile/test/       Unitários e fluxos de widget com a API em memória (support/fake_api.dart, papel do MSW)
mobile/integration_test/  E2E no emulador contra a API real
docs/              Harness: arquitetura, domínio, regras, spec, decisões, uso de IA, memória
.agents/           Skills (procedimentos) e agentes especializados reutilizáveis
```

Mais detalhes: [`docs/architecture.md`](docs/architecture.md).

## 3. Comandos (exatos)

| Objetivo | Comando |
|---|---|
| Subir tudo (db + api + web) | `docker compose up -d --build` → web `http://localhost:3000`, Swagger `http://localhost:8080/swagger-ui.html` |
| API local **sem Docker** (PostgreSQL embarcado, seed incluso) | `cd api && mvn spring-boot:test-run -Dspring-boot.run.main-class=com.prolog.fleet.LocalDevApplication` |
| Testes da API (unit + integração + cobertura JaCoCo) | `cd api && mvn verify` (relatório em `api/target/site/jacoco`) |
| Instalar client | `cd web && npm ci` |
| Client em dev (proxy `/api` → `:8080`) | `cd web && npm run dev` → `http://localhost:5173` |
| Lint / tipos / testes / cobertura / build | `npm run lint` · `npm run typecheck` · `npm test` · `npm run test:coverage` · `npm run build` |
| E2E (stack no ar) | `cd web && npx playwright install chromium && npm run e2e` (Docker: `E2E_BASE_URL=http://localhost:3000`; navegador local: `PW_CHANNEL=msedge` ou `chrome`) |
| Flutter: dependências / análise / testes | `cd mobile && flutter pub get` · `flutter analyze` · `flutter test` |
| Flutter no emulador Android (API em `10.0.2.2:8080`) | `cd mobile && flutter run -d emulator-5554` · E2E: `flutter test integration_test -d emulator-5554` |
| Flutter Web no Docker | `docker compose up -d --build mobile-web` → `http://localhost:3001` |
| Verificação completa | `./scripts/verify.sh` (ou `scripts\verify.ps1`) |
| Hooks de qualidade | `git config core.hooksPath .githooks` |

Credenciais locais (somente avaliação): `admin` / `Prolog@2026` (definidas por `APP_ADMIN_*`, nunca em migration).

## 4. Convenções

**Gerais**
- Código (identificadores) em inglês; textos de UI, mensagens de erro e documentação em português.
- Toda regra de negócio nova: implementar no **domínio**, cobrir com teste unitário, documentar em `docs/business-rules.md`. O client pode **replicar** validações de formato/limite para UX, nunca ser a única barreira.
- Não invente regra de negócio fora do contexto do desafio. Na dúvida, registre a interpretação em `docs/decisions.md`.

**API**
- Dependências apontam para dentro: `web → application → domain`; `infrastructure` implementa portas do domínio. O domínio não importa Spring, JPA, Jackson nem Lombok.
- Entidades de domínio validam invariantes no construtor/métodos e lançam `BusinessRuleException` (422), `NotFoundException` (404, recebe um `NotFoundException.Resource`, que define o código `<RECURSO>_NOT_FOUND`; nunca derive código de texto em português) ou `ConflictException` (409) com `code` estável em UPPER_SNAKE_CASE.
- DTOs são `record`s com Bean Validation (400 com `errors[]`). Respostas de erro sempre RFC 7807 via `GlobalExceptionHandler`.
- Schema só muda por **nova** migration Flyway (`V{n}__descricao.sql`); nunca edite migration já aplicada. `ddl-auto=validate` garante que entidade e schema batem.
- Restrições críticas também no banco (CHECK, UNIQUE, índices únicos parciais).
- Listagens paginadas: `page`, `size` (≤100), `sort` (whitelist por recurso; inválido → 400 `INVALID_SORT`), `direction`. Busca textual sempre por `Paging.containsIgnoringAccents` (ignora maiúsculas e acentos).
- Respostas de erro de cada operação aparecem no Swagger automaticamente (`OpenApiConfig`, schema `Problem`); códigos novos entram na descrição do status correspondente.
- Cabeçalhos de segurança: os de `/api/` vêm da API; os do SPA vêm de `web/security-headers.conf`, incluído em cada `location` do nginx que gera resposta própria (ADR-024).
- Regras de eixo ficam no domínio e o client só as espelha para UX (`features/vehicles/axleDimension.ts`): mesma medida no eixo (ADR-021) e mesma quantidade de pneus em cada lado, aplicada no desvínculo; a troca num eixo completo é pela substituição (ADR-025).
- Client Flutter: mesmas regras de UX do React. Consultas em providers (`core/providers.dart`, chave = parâmetros); alterações só pelos ViewModels de cada feature, que invalidam as consultas afetadas. Versões fixadas no `pubspec.yaml` (transitivas em `dependency_overrides`), publicadas há mais de duas semanas.
- Lombok apenas em entidades JPA (`infrastructure/persistence/entity`).
- Mensagens de validação sempre em PT-BR (`spring.web.locale=pt_BR` + `locale-resolver: fixed`); não dependa do `Accept-Language`.

**Web**
- Server state com TanStack Query (chaves em `lib/queryKeys.ts`; invalide após mutações); estado de sessão em Zustand; filtros/paginação na URL (`useListParams`).
- Formulários: React Hook Form + Zod (`lib/validation.ts`), tipados como `useForm<z.input<S>, unknown, z.output<S>>`; campos numéricos com `numberField`; erros de campo da API aplicados com `applyApiErrors`. Modal com formulário que muda de registro (ex.: resolver item) remonta o formulário com `key={registro.id}` em vez de reaproveitá-lo com `reset()` (ver `memory.md`).
- Escolha de registros de outra entidade (veículo, responsável, fornecedor, produto) usa os seletores de `components/Pickers.tsx` (`Combobox` com busca paginada no servidor). Nunca carregue listas inteiras em um `<select>`.
- UI só com componentes de `design-system/` e tokens de `styles/tokens.css` (sem cores soltas). Navegação com aparência de botão usa `ButtonLink` (nunca `<Link><Button/></Link>`).
- Responsivo obrigatório: sem rolagem horizontal a partir de 360px; tabelas viram cartões < 768px; menu vira gaveta < 1024px; modais viram bottom sheet < 640px.
- Acessibilidade: todo campo com `label`; botões só-ícone usam `IconButton` (rótulo obrigatório); modais via `Modal` (foco preso, ESC).

## 5. Restrições — o que o agente NÃO deve fazer

- Não colocar regra de negócio no client nem em controllers/adapters (somente no domínio).
- Não editar migrations existentes, não usar `ddl-auto=update/create`, não desabilitar `validate`.
- Não enfraquecer a segurança: não liberar rotas em `SecurityConfig`, não versionar segredos reais, não guardar token em `localStorage`, não confiar em `Content-Type`/extensão de upload (use `FileTypeDetector`).
- Não remover nem afrouxar testes para "passar o build"; teste quebrado = corrigir causa ou atualizar a expectativa justificando.
- Não adicionar dependência sem registrar o motivo em `docs/decisions.md`, nem introduzir versão com vulnerabilidade alta/crítica (na CI, `npm audit --omit=dev --audit-level=high` bloqueia as dependências de produção e a auditoria completa roda sem bloquear; Dependabot mantém as atualizações).
- Não alterar `.github/workflows`, `docker-compose.yml` ou Dockerfiles sem rodar a verificação correspondente.
- Não fazer push, publicar pacotes ou executar ações destrutivas no banco sem pedido explícito.

## 6. Definição de pronto

1. `./scripts/verify.sh` passa (API `mvn verify` + web lint/tipos/testes/build).
2. Fluxo afetado coberto por teste (unitário de regra; integração de endpoint; integração/E2E de tela quando houver UI).
3. Docs do harness atualizados quando houver mudança de regra, endpoint, arquitetura ou decisão.

## 7. Documentos do harness

| Documento | Conteúdo |
|---|---|
| [`docs/architecture.md`](docs/architecture.md) | Camadas, fluxo de dados, integração API ↔ client, segurança |
| [`docs/domain.md`](docs/domain.md) | Glossário e modelo do negócio |
| [`docs/business-rules.md`](docs/business-rules.md) | Invariantes verificáveis (com onde são garantidas e testadas) |
| [`docs/spec.md`](docs/spec.md) | Spec/plano de execução, critérios de aceite e mudanças de plano |
| [`docs/decisions.md`](docs/decisions.md) | ADRs simplificados |
| [`docs/ai-usage.md`](docs/ai-usage.md) | Papéis (candidato × agente), pedidos do candidato em ordem, erros corrigidos e quem os detectou, validação |
| [`docs/memory.md`](docs/memory.md) | Memória do projeto: armadilhas conhecidas e aprendizados (leia antes de depurar) |
| [`.agents/skills/`](.agents/skills) | Procedimentos passo a passo (novo endpoint, nova tela, migration, verificação) |
| [`.agents/agents/`](.agents/agents) | Papéis especializados (revisor back-end, front-end, segurança, guardião da documentação) |
