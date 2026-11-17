# Arquitetura

## 1. Visão de componentes

```
Navegador ──HTTPS──► nginx (web) ──/api──► Spring Boot (api) ──JDBC──► PostgreSQL
                      │ SPA estático                │
                      └─ assets com hash            └─ volume de arquivos (uploads)
```

- Em produção (Docker Compose) o navegador fala com **uma única origem** (`:3000`): o nginx serve o SPA e faz proxy de `/api/*` para a API. Não há CORS no fluxo normal; a API ainda restringe CORS a origens configuradas.
- Em desenvolvimento o Vite faz o mesmo proxy (`/api` → `:8080`).

## 2. API — arquitetura limpa (hexagonal)

```
web (controllers, DTOs, erros)  ──►  application (casos de uso)  ──►  domain (regras + portas)
                                                                         ▲
infrastructure (JPA, segurança, storage, config) ── implementa portas ───┘
```

| Camada | Responsabilidade | Pode depender de |
|---|---|---|
| `domain` | Entidades (`Vehicle`, `Tire`, `TireMounting`, `ServiceOrder`, `ServiceOrderItem`, `Product`...), value objects (`Plate`, `Cnpj`, `TireDimension`, `CostSummary`), invariantes, exceções, **portas** (`VehicleRepository`...) | Somente JDK |
| `application` | Casos de uso transacionais (`VehicleService`, `TireMountingService`, `TireService`, `ServiceOrderService`, `AttachmentService`, `CatalogService`, `AuthService`), visões de leitura, portas de saída (`FileStorage`, `TokenIssuer`, `PasswordHasher`) | domain (+ anotações `@Service/@Transactional`) |
| `infrastructure` | Adapters JPA (entidades `*Entity` + Spring Data + mapeamento domínio↔entidade), JWT, BCrypt, rate limit, armazenamento em disco, configuração | application, domain, frameworks |
| `web` | Controllers REST, DTOs (records + Bean Validation), paginação, arquivos, `GlobalExceptionHandler` | application, domain |

### Fluxo de uma requisição (ex.: vincular pneu)

1. `POST /api/v1/vehicles/{id}/tires` → `SecurityFilterChain` valida o JWT (claim `role`).
2. `VehicleController` valida o DTO (`@Valid`) e chama `TireMountingService.mount`.
3. O caso de uso carrega `Vehicle` e `Tire` pelas portas, aplica as regras (`Vehicle.requirePosition`, posição livre, `Tire.markMounted`) e persiste `Tire` + `TireMounting` na mesma transação.
4. O banco reforça a regra com índices únicos parciais (`removed_at IS NULL`). Violação concorrente vira 409 (`DataIntegrityViolationException` → `GlobalExceptionHandler`).
5. A resposta (`VehicleDetailsResponse`) traz o diagrama atualizado, evitando nova consulta do client.

### Persistência

- Entidades JPA separadas do domínio (mapeamento explícito nos adapters). `@Version` em veículo, pneu, produto e OS (lock otimista).
- `open-in-view=false`, `default_batch_fetch_size=50` e `@BatchSize` evitam N+1 nas listagens.
- Flyway: `V1__create_schema.sql` (tabelas, FKs, CHECKs, índices), `V2__reference_data.sql` (tipos de veículo + diagramas, catálogo de serviços), `db/seed/V1000__demo_data.sql` (mock coerente com as regras).

### Modelo relacional

```
vehicle_type 1─N tire_position
vehicle_type 1─N vehicle 1─N vehicle_photo
vehicle 1─N tire_mounting N─1 tire ; tire_mounting N─1 tire_position
vehicle 1─N service_order 1─N service_order_item 1─N item_service N─1 service_type
                                                  1─N item_product N─1 product
service_order N─1 collaborator | supplier ; service_order 1─N service_order_attachment
app_user
```

## 3. Segurança

| Ameaça | Mitigação |
|---|---|
| Acesso não autenticado | Toda rota `/api/**` exige JWT com `role=ADMIN`; `anyRequest().denyAll()` para o resto. Públicos: login, health e (configurável) Swagger |
| Token forjado/expirado | HS256 com segredo ≥ 32 chars (a app não sobe sem ele), validação de `iss`, `exp` e claim `role`; TTL padrão 8h |
| Força bruta no login | Rate limit por IP (10/min, configurável) → 429 com `Retry-After`; BCrypt custo 12; resposta e tempo iguais para usuário inexistente |
| Enumeração de usuários | Mensagem genérica "Usuário ou senha inválidos" |
| Upload malicioso | Tipo detectado por **magic bytes** (whitelist), limite de tamanho, nome sanitizado, arquivo salvo com UUID fora de pasta pública, download com `Content-Disposition`, `nosniff` e `CSP: sandbox` |
| Injeção SQL | Somente JPA/Criteria com parâmetros; `LIKE` com curingas escapados; ordenação por whitelist |
| Vazamento de detalhes | RFC 7807 sem stack trace; `server.error.include-*=never`; actuator só `health` |
| Clickjacking/XSS | `X-Frame-Options: DENY`, CSP restritiva no nginx, `Referrer-Policy: no-referrer`, React escapa conteúdo. Uma fonte por tipo de resposta: API em `/api/`, nginx (`security-headers.conf`) no SPA (ADR-024) |
| CSRF | Não se aplica: API stateless com Bearer no header (sem cookies) |
| Concorrência | Lock otimista (`@Version`) + índices únicos parciais → 409; adicionar ou resolver itens bloqueia a OS (`SELECT ... FOR UPDATE`), serializando alterações simultâneas (ADR-022) |
| Segredos | Somente variáveis de ambiente; admin criado no boot a partir de `APP_ADMIN_*` |
| Sessão no client | Token em `sessionStorage` (some ao fechar a aba); 401 encerra a sessão |

## 4. Client — arquitetura

```
main.tsx → App (QueryClientProvider, ToastProvider, RouterProvider)
  └─ router (lazy por rota) → RequireAuth (valida /auth/me) → AppLayout → páginas (features/*)
       páginas → hooks (useQuery/useMutation) → api/endpoints → http (axios + interceptors)
       páginas → design-system (componentes puros) + lib (format/labels/validation)
```

- **Estado do servidor**: TanStack Query (cache, `keepPreviousData` na paginação, invalidação por chaves centralizadas, retry só para rede/5xx).
- **Estado de sessão**: Zustand persistido em `sessionStorage`.
- **Estado de tela compartilhável**: filtros e página na URL.
- **Erros**: `ApiError` normaliza RFC 7807 → mensagens amigáveis; `QueryState` padroniza carregando/erro/vazio; `errorElement` nas rotas; 401 global → logout.
- **Design system**: tokens CSS da identidade Prolog (azul `#0439D3`, azul-marinho `#042688`, destaque `#00EFFF`, Prompt + Figtree), componentes acessíveis.

## 5. Integração API ↔ client (todos os endpoints consumidos)

| Endpoint | Tela |
|---|---|
| `POST /auth/login`, `GET /auth/me` | Login, `RequireAuth` |
| `GET /vehicle-types` | Formulário de veículo, filtro da listagem |
| `GET/POST /vehicles`, `GET/PUT /vehicles/{id}` | Lista, cadastro/edição, detalhe |
| `POST /vehicles/{id}/tires`, `DELETE /vehicles/{id}/tires/{tireId}`, `POST /vehicles/{id}/tires/{tireId}/replacement` | Diagrama (modais de vincular, desvincular e substituir) |
| `POST /vehicles/{id}/photos`, `GET .../photos/{photoId}/content` | Galeria de fotos |
| `GET/POST /tires`, `GET/PUT /tires/{id}`, `PATCH .../pressure`, `PATCH .../status` | Lista, cadastro/edição, detalhe (modais pressão/movimentar), modal de vincular |
| `GET/POST /products`, `GET /service-types`, `GET/POST /suppliers`, `GET/POST /collaborators` | Telas de cadastro, abertura e resolução de OS |
| `GET/POST /service-orders`, `GET /service-orders/{id}`, `POST .../items`, `POST .../items/{itemId}/resolution` | Lista, painel, abertura, detalhe |
| `POST .../attachments`, `GET .../attachments/{id}/content` | Card de anexos |

## 6. Testes

| Nível | Ferramenta | O que cobre |
|---|---|---|
| Unitário (API) | JUnit 5 + AssertJ + Mockito | Invariantes do domínio, casos de uso com portas mockadas, detecção de tipo de arquivo |
| Integração (API) | Spring Boot Test + MockMvc + **PostgreSQL real embarcado (zonky)**, banco restaurado a cada teste | Todos os endpoints, segurança (401/429/CORS/headers), migrations + seed, constraints do banco |
| Componente (web) | Vitest + Testing Library | Design system (Button, Field, Modal, DataTable, Pagination, FileDropzone, Combobox), TireDiagram |
| Integração (web) | Vitest + MSW (API em memória) | Login, sessão expirada, listagem/filtro/erro, validação de formulários, vínculo de pneu, abertura e resolução de OS, pneus (cadastro, pressão, movimentação, medida travada) e cadastros de apoio |
| E2E | Playwright (desktop + Pixel 7) contra stack real | Fluxos ponta a ponta e ausência de quebra/rolagem horizontal no celular |
