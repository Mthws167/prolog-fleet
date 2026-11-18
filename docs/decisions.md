# Decisões técnicas (ADR simplificado)

Formato: **Contexto → Decisão → Alternativas descartadas → Consequências**. Status de todas: *aceita*.

## ADR-001 — Arquitetura limpa (hexagonal) na API
- **Contexto:** o teste avalia SOLID e qualidade; o solicitante pediu arquitetura limpa. As regras (posição única, fechamento automático, estoque) precisam ser testáveis sem banco.
- **Decisão:** camadas `domain` (Java puro + portas), `application` (casos de uso), `infrastructure` (adapters) e `web`. Entidades de domínio separadas das entidades JPA, com mapeamento explícito.
- **Alternativas:** MVC em camadas com entidades JPA ricas (menos código, mas acopla regra a framework); domínio anotado com JPA (meio-termo, mas vaza persistência para o domínio).
- **Consequências:** + regras testadas em milissegundos e independentes de framework; + troca de persistência sem tocar no domínio. − mais classes e código de mapeamento; − `@Transactional/@Service` na camada de aplicação (concessão pragmática).

## ADR-002 — Spring Data JPA + Specifications
- **Contexto:** opcional "JPA ou jdbcTemplate" tornou-se obrigatório; listagens precisam de filtros, paginação e ordenação.
- **Decisão:** Spring Data JPA com `JpaSpecificationExecutor`, ordenação por whitelist, `@Version` para lock otimista, `@BatchSize`/`default_batch_fetch_size` contra N+1, `open-in-view=false`.
- **Alternativas:** jdbcTemplate (SQL explícito, porém mais código para paginação/filtros dinâmicos); QueryDSL (dependência e geração de código extras).
- **Consequências:** + filtros compostos seguros; + `ddl-auto=validate` confere entidade × schema. − atenção a carregamento preguiçoso (resolvido com transações nos casos de uso).

## ADR-003 — PostgreSQL + Flyway com seed separável
- **Decisão:** `db/migration` (schema e dados de referência, sempre aplicados) e `db/seed` (dados mockados, aplicados por padrão). `FLYWAY_LOCATIONS=classpath:db/migration` sobe sem mock.
- **Alternativas:** seed via `CommandLineRunner` em Java (mistura dados com código); `data.sql` (sem versionamento).
- **Consequências:** + "sobe com dados" no Docker; + o seed é validado pelos testes de integração (roda contra PostgreSQL real). − seed precisa ser mantido coerente com as regras (documentado no próprio SQL).

## ADR-004 — Vínculo de pneu como histórico + índices únicos parciais
- **Contexto:** "um veículo não pode ter dois pneus na mesma posição" é a regra central.
- **Decisão:** tabela `tire_mounting` (aplicação/remoção). Regra no caso de uso **e** no banco: `UNIQUE (vehicle_id, tire_position_id) WHERE removed_at IS NULL` e `UNIQUE (tire_id) WHERE removed_at IS NULL`.
- **Alternativas:** coluna `vehicle_id/position` no próprio pneu (perde histórico e não impede duplicidade sob concorrência).
- **Consequências:** + histórico por pneu; + garantia mesmo com requisições simultâneas (409). − consulta do diagrama exige junção.

## ADR-005 — Autenticação JWT stateless (Spring OAuth2 Resource Server)
- **Contexto:** "segurança completa da API".
- **Decisão:** `POST /auth/login` emite JWT HS256 (TTL 8h) com `iss`, `sub`, `role`; `oauth2ResourceServer().jwt()` valida. Segredo obrigatório (≥ 32 chars) via ambiente; admin criado no boot por `APP_ADMIN_*`; senhas BCrypt(12).
- **Alternativas:** sessão com cookie (exigiria CSRF e afinidade de sessão); Keycloak/OAuth externo (pesado para o escopo); JJWT manual (reinventa validação).
- **Consequências:** + API stateless e escalável; + padrão do Spring. − sem revogação imediata de token (mitigado por TTL curto e logout no client); sem refresh token (fora do escopo).

## ADR-006 — Rate limit de login em memória
- **Decisão:** filtro por IP (janela fixa, 10 tentativas/min configurável) com 429 + `Retry-After`; IP real via `forward-headers-strategy=native` (proxy interno confiável).
- **Alternativas:** Bucket4j/Redis (melhor para várias réplicas, mas infraestrutura extra).
- **Consequências:** + simples e eficaz para uma instância. − em múltiplas réplicas o limite é por instância (documentado).

## ADR-007 — Armazenamento de arquivos atrás de uma porta
- **Decisão:** porta `FileStorage` com `LocalFileStorage` (volume Docker). Nome em disco = UUID; tipo validado por magic bytes (`FileTypeDetector`); download autenticado com `nosniff` e `CSP: sandbox`.
- **Alternativas:** BLOB no PostgreSQL (incha o banco e backups); S3/MinIO (infra extra para o teste).
- **Consequências:** + troca para S3 só exige novo adapter. − arquivo órfão possível se a transação falhar após gravar (mitigado com remoção compensatória).

## ADR-008 — Erros em RFC 7807 com `code`
- **Decisão:** `GlobalExceptionHandler` único: 400 (validação, com `errors[]`), 401, 404, 409, 413, 422 (regra de negócio), 429, 500 genérico. Handler padrão do Boot desativado para não haver dois formatos.
- **Consequências:** + client mapeia erros de campo automaticamente e mostra mensagens de negócio legíveis.

## ADR-009 — Testes de integração com PostgreSQL real embarcado (zonky)
- **Contexto:** o ambiente de desenvolvimento não tinha Docker; H2 não executa as migrations (índices parciais, regex CHECK, CTEs com INSERT).
- **Decisão:** `embedded-database-spring-test` (zonky) com PostgreSQL 16 real e banco restaurado após cada teste; também usado no runner local sem Docker (`LocalDevApplication`).
- **Alternativas:** Testcontainers (exige Docker); H2 em modo PostgreSQL (falso positivo).
- **Consequências:** + testa migrations, seed e constraints reais; + roda igual em CI e máquinas sem Docker. − download dos binários do PostgreSQL na primeira execução.

## ADR-010 — Estado no client: TanStack Query + Zustand + URL
- **Decisão:** dados do servidor no TanStack Query (cache, invalidação, `keepPreviousData`); sessão no Zustand (`sessionStorage`); filtros/página na URL; formulários com React Hook Form + Zod.
- **Alternativas:** Redux Toolkit/RTK Query (mais cerimônia); Context API puro (re-renderizações e cache manual).
- **Consequências:** + pouco código de estado; + links compartilháveis com filtros. − duas bibliotecas de estado (papéis distintos e documentados).

## ADR-011 — Design system próprio (CSS Modules + tokens)
- **Contexto:** exigência de design system e de seguir o manual da Prolog.
- **Decisão:** tokens CSS extraídos do Figma (azul `#0439D3`, azul-marinho `#042688`, destaque `#00EFFF`, laranja só como apoio, Prompt + Figtree, quadrados arredondados, chevrons) e componentes próprios acessíveis.
- **Alternativas:** MUI/Chakra (visual genérico e customização pesada); Tailwind (rápido, porém tokens espalhados no markup).
- **Consequências:** + identidade fiel e bundle enxuto. − manutenção dos componentes é nossa.

## ADR-012 — Interpretações de regras não explícitas no enunciado
Registradas para não "inventar" regra sem rastreabilidade (todas derivadas do texto do teste):
1. Odômetro nunca diminui ("leitura acumulada"); abrir OS atualiza a km do veículo.
2. Pneu novo entra **disponível**; "em uso" só por vínculo; ao desvincular, o usuário escolhe o destino (disponível/análise/descartado).
3. Descartado é estado final.
4. Placa e número de fogo são imutáveis (identificadores).
5. Tipo do veículo só muda sem pneus aplicados (as posições deixariam de existir).
6. Custo unitário do produto é congelado na OS (histórico de custo não muda com reajuste de preço).
7. Anexos podem ser enviados após o fechamento (comprovação do serviço).
8. Faixas físicas de validação (pressão 0–200 PSI, dimensão do pneu, ano ≥ 1950) evitam dados absurdos.
- **Não** foram criadas regras como bloqueio de OS para veículo inativo, compatibilidade de medida pneu × veículo ou alertas de pressão, por não constarem no enunciado. (A medida única **por eixo** passou a valer por pedido do solicitante: ADR-021.)

## ADR-013 — nginx como proxy de mesma origem
- **Decisão:** o container web serve o SPA e faz proxy de `/api` → `api:8080`, com CSP, `X-Frame-Options`, cache de assets e `client_max_body_size` compatível com uploads.
- **Consequências:** + sem CORS em produção, URL da API não exposta ao bundle; + headers de segurança centralizados.

## ADR-014 — Lombok apenas nas entidades JPA
- **Decisão:** reduzir boilerplate de getters/setters em `infrastructure/persistence/entity`; domínio e DTOs usam `record`s/código explícito.
- **Consequências:** + entidades curtas. − processador de anotações configurado no `pom.xml`.

## ADR-015 — Perfil único (ADMIN)
- **Contexto:** o enunciado não define perfis de acesso.
- **Decisão:** todos os endpoints exigem `ROLE_ADMIN`; o modelo de usuário já tem `role` para evolução.
- **Consequências:** + segurança sem regra inventada. − RBAC granular fica para evolução.

## ADR-016 — Código de posição no padrão do documento
- **Decisão:** `EIXO + LADO + ÍNDICE` (ex.: `111`, `212`), exatamente como a imagem do Truck do enunciado; CHECK no banco garante consistência entre código, eixo, lado e índice.

## ADR-018 — Spring Boot 4.1 e dependências sem vulnerabilidades conhecidas
- **Contexto:** a revisão pós-entrega (`npm audit`) apontou vulnerabilidades em React Router 6 (moderada), Zod 3 (alta) e Vite 5/Vitest 2 (críticas, só em desenvolvimento); a linha 3.x do Spring Boot saiu do suporte gratuito em 2026.
- **Decisão:** atualizar para Spring Boot 4.1.2 (Spring 7, Jackson 3, starters modulares `webmvc`/`flyway`/`webmvc-test`, springdoc 3.2, zonky 2.8), React Router 7.18, Zod 4.6, @hookform/resolvers 5.9, Vite 6.4 e Vitest 4.1 — sempre versões publicadas há mais de duas semanas. MSW fixado em 2.13.3 para deduplicar `set-cookie-parser` com o React Router. CI passa a rodar `npm audit --audit-level=high` e `dependency-review-action` em PRs; Dependabot semanal para Maven, npm, Docker e Actions.
- **Alternativas:** ficar no Boot 3.5 (também fora do suporte gratuito); OWASP Dependency-Check no Maven (lento e exige chave da NVD).
- **Consequências:** + 0 vulnerabilidades conhecidas e versões suportadas; + atualizações contínuas e revisáveis. Em nov/2026, por decisão do candidato, a auditoria passou a bloquear só as dependências de produção (`--omit=dev`): um advisory sem versão corrigida em ferramenta de build (GHSA-fc5q-39xc-vjpf, picomatch) travaria a CI sem risco para quem usa a aplicação; a auditoria completa continua no log, sem bloquear. − migração de major (imports de teste e Jackson mudaram de pacote; Zod 4 separou tipos de entrada e saída dos formulários).

## ADR-019 — Seletores com busca no servidor (Combobox)
- **Contexto:** a abertura de OS e a resolução de item carregavam veículos, responsáveis, fornecedores e produtos em `<select>` com até 100 registros: com a frota crescendo, o 101º ficaria inalcançável.
- **Decisão:** componente `Combobox` no design system (padrão ARIA 1.2 *list autocomplete*, teclado, estados de carregando/vazio/erro, lista no fluxo do layout) e seletores em `components/Pickers.tsx` que buscam no servidor com debounce (20 por página) usando os filtros `search` já existentes na API. Nenhum endpoint novo.
- **Alternativas:** aumentar o `size` (só adia o problema); biblioteca de select (dependência extra e estilo fora do design system).
- **Consequências:** + escala para qualquer volume; + acessível e testado. − um clique/digitação a mais que um select pequeno.

## ADR-020 — Idioma fixo das mensagens de validação
- **Decisão:** `spring.web.locale=pt_BR` com `locale-resolver: fixed`: as mensagens padrão do Bean Validation saem sempre em português, independentemente do `Accept-Language` (antes, um navegador em inglês recebia "must be greater than...").
- **Consequências:** + experiência consistente. − não há internacionalização (fora do escopo).

## ADR-021 — Mesma medida de pneu em todo o eixo
- **Contexto:** requisito do solicitante após a entrega: um eixo não pode ter pneus de medidas diferentes, e ao escolher um pneu as opções do mesmo eixo devem se limitar à medida dele.
- **Decisão:** regra no domínio (`Tire.requireSameDimensionOnAxle`), aplicada por `TireMountingService.mount` comparando com os pneus ativos do mesmo eixo (422 `AXLE_DIMENSION_MISMATCH`). `GET /tires` ganhou os filtros `width`, `aspectRatio` e `rim`; o modal de vínculo deriva a medida do eixo a partir do diagrama e lista apenas pneus disponíveis dessa medida. Para a regra não ser contornada pela edição, a medida de um pneu em uso fica bloqueada (422 `TIRE_DIMENSION_LOCKED`). O seed já respeita a regra.
- **Alternativas:** constraint no banco (exigiria desnormalizar a medida em `tire_mounting` ou trigger); só filtrar no client (a API continuaria aceitando eixos mistos).
- **Consequências:** + regra garantida no servidor e refletida na tela, com mensagem que cita a medida do eixo. − dois vínculos simultâneos de medidas diferentes no mesmo eixo vazio não são serializados (janela mínima; o operador vê o diagrama atualizado em seguida).

## ADR-022 — Bloqueio da OS ao alterar itens
- **Contexto:** a varredura de bugs provou com teste que duas resoluções simultâneas da mesma OS não se enxergavam. O item não tem versão própria e resolver um item que não fecha a OS não altera a linha da OS, então o `@Version` da OS não detectava o conflito. Resultado: a OS ficava aberta com todos os itens resolvidos (viola O6) ou o mesmo item era resolvido duas vezes, duplicando serviços e custos (viola O5).
- **Decisão:** `addItem` e `resolveItem` carregam a OS com `SELECT ... FOR UPDATE` (`findByIdForUpdate`). Alterações na mesma OS rodam em sequência; a segunda lê o que a primeira gravou e fecha a OS ou recusa o item já resolvido (422). Falhas de lock (deadlock ou timeout do banco) viram 409 `CONCURRENT_UPDATE`.
- **Alternativas:** `@Version` no item (não resolve o fechamento, pois cada transação altera um item diferente); forçar incremento de versão da OS (detecta, mas devolve 409 para uma operação válida que só precisava esperar).
- **Consequências:** + O5 e O6 garantidas também sob concorrência, sem erro para o usuário; + teste de regressão que falha sem o bloqueio. − alterações na mesma OS esperam umas pelas outras (transações curtas; OS diferentes não se afetam).

## ADR-023 — Busca sem acento e migrations depois do seed
- **Contexto:** o sistema é em português; buscar "joao" ou "volkswagen" não encontrava "João" ou "Volkswágen".
- **Decisão:** extensão `unaccent` do PostgreSQL (migration V3) e um único helper, `Paging.containsIgnoringAccents`, que compara `unaccent(lower(coluna)) LIKE unaccent(padrão)` com curingas escapados; usado em todas as buscas textuais. Como o seed é `V1000`, migrations novas chegam "antes" dele em bancos já criados, então o Flyway roda com `out-of-order`.
- **Alternativas:** colunas normalizadas (mais escrita e risco de divergência); `ILIKE` (resolve maiúsculas, não acentos).
- **Consequências:** + busca natural para o usuário; + upgrade de bancos existentes sem recriar volume (validado no Docker). − o `LIKE` com função não usa índice B-tree (com volume grande, índice trigram `pg_trgm`); − `CREATE EXTENSION` exige permissão no banco.

## ADR-024 — Cabeçalhos de segurança: uma fonte por tipo de resposta
- **Contexto:** o nginx declarava os cabeçalhos no nível `server`, herdados por `/api/`: as respostas da API chegavam com `nosniff` e CSP duplicados. Além disso, como `location /` declara os próprios `add_header`, ela não herdava o `Permissions-Policy` do `server`.
- **Decisão:** a API (Spring Security) define os cabeçalhos das respostas de `/api/`; o nginx define os do SPA e dos assets por um único arquivo, `security-headers.conf`, incluído só onde ele gera a resposta.
- **Consequências:** + cada cabeçalho aparece uma vez em cada resposta (validado com `curl`); + o HTML voltou a ter `Permissions-Policy`. − quem criar uma `location` nova no nginx precisa incluir o arquivo (anotado no próprio arquivo).

## ADR-025 — Lados do eixo com a mesma quantidade de pneus
- **Contexto:** requisito do solicitante após a entrega: se existe pneu de um lado do eixo, o outro lado também precisa ter. O solicitante definiu os detalhes: os dois lados com a **mesma quantidade** (vale para rodado duplo), vínculo **um lado por vez** e troca de pneu por **substituição**. O seed tinha o eixo 3 do QWE4F56 só com o lado direito.
- **Decisão:** a regra fica no domínio (`AxleBalance`) e é aplicada no desvínculo: ele não pode deixar o eixo mais desbalanceado do que estava (422 `AXLE_UNBALANCED`), o que ainda permite desfazer um vínculo que deixou o eixo desigual durante a montagem. Para trocar um pneu num eixo completo há `POST /vehicles/{id}/tires/{tireId}/replacement`, que encerra o vínculo atual e cria o novo na mesma posição numa transação (o antigo é gravado antes por causa do índice único da posição ativa). O modal do pneu aplicado ganhou **Substituir pneu** (lista só pneus da medida do eixo) e desabilita o desvínculo bloqueado com a explicação. Migration de seed `V1001` completa o eixo 3 do QWE4F56 com PN0019 e PN0020 (mesma medida).
- **Alternativas:** exigir o par no vínculo (impede montar um eixo vazio, já que o vínculo é de um pneu por vez); desvínculo em par (o solicitante preferiu só a substituição); constraint no banco (a regra depende de contagem por eixo e lado, exigiria trigger).
- **Consequências:** + a regra não deixa o eixo perder um lado depois de montado e a troca continua possível; + client e API usam a mesma conta. − um eixo pode ficar desigual enquanto está sendo montado (decisão do solicitante); − como no ADR-021, dois desvínculos simultâneos no mesmo eixo não são serializados.

## ADR-026 — Client Flutter com as mesmas funcionalidades do React
- **Contexto:** o enunciado trata as três stacks como diferencial; o candidato pediu o client Flutter com todas as funcionalidades do React. Escolhas do candidato: alvos Android, iOS e Web; Riverpod + MVVM; SDK atualizado para a estável mais nova com mais de duas semanas (3.47.9).
- **Decisão:** `mobile/` consome a mesma API, sem endpoint novo. Camadas espelham o React: `core/api` (Dio, modelos com JSON escrito à mão, `ApiError` do RFC 7807), providers de consulta com cache por parâmetros (papel do TanStack Query), sessão num `Notifier` guardada no Keychain/Keystore (papel do Zustand), go_router com as mesmas rotas e filtros na URL, ViewModels por feature para as alterações. Regras replicadas para UX (medida do eixo, desvínculo que desbalanceia, validações de formulário) com testes próprios; a API continua sendo a fonte da verdade. A Web sobe no Docker (`mobile-web`, porta 3001) por nginx de mesma origem; o SDK vem do repositório oficial na tag exata, porque não há imagem pública da 3.47.9. A CSP do nginx ganhou `wasm-unsafe-eval` e `worker-src blob:`, exigidos pelo renderizador do Flutter; a origem `localhost:3001` entrou no CORS da API.
- **Alternativas:** Bloc (mais verboso); geração de código (freezed/json_serializable) — mais arquivos e build_runner para poucos modelos; Flutter só para Web (o diferencial é o app mobile).
- **Consequências:** + avaliador abre o app sem instalar nada (porta 3001) ou roda no emulador; + mesmas telas, textos e regras nos dois clients. − duas bases de UI para manter; − iOS configurado, mas não compilado nem testado (exige Mac); − HTTP sem TLS só no build de desenvolvimento do Android.

## ADR-017 — Token em `sessionStorage`
- **Decisão:** guardar o JWT em `sessionStorage` e enviar em `Authorization`.
- **Alternativas:** cookie `HttpOnly` (melhor contra XSS, porém exige CSRF e configuração de cookie/same-site).
- **Consequências:** + simples e sem CSRF. − exposto a XSS (mitigado por CSP restritiva, React escapando conteúdo e TTL).
