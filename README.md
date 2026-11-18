# Prolog Frota — Teste Prático Full Stack (Pleno)

[![CI](https://github.com/Mthws167/prolog-fleet/actions/workflows/ci.yml/badge.svg)](https://github.com/Mthws167/prolog-fleet/actions/workflows/ci.yml)

Gestão de frota com **veículos**, **pneus** vinculados por posição no diagrama do veículo e **Ordens de Serviço Avulsas** com itens, serviços, produtos do estoque, custos e anexos.

## Tour de 5 minutos

1. Suba tudo com `docker compose up -d --build` e acesse **http://localhost:3000** (`admin` / `Prolog@2026`). O banco já vem com dados de demonstração.
2. **Painel**: visão geral da frota e das OS abertas.

   ![Painel com indicadores da frota e OS abertas](docs/images/painel.jpg)

3. **Veículos → QWE4F56**: o diagrama mostra cada posição no padrão do enunciado (`111`, `212`...). Posições livres aparecem tracejadas.

   ![Diagrama de pneus do Truck com eixos, posições e pressões](docs/images/diagrama-de-pneus.jpg)

4. Clique em um pneu aplicado: os dois lados de um eixo precisam ter a mesma quantidade de pneus, então o desvínculo fica bloqueado e a troca é feita por **Substituir pneu**, que lista só pneus da medida do eixo e pergunta o destino do pneu que sai (estoque, análise ou descarte). Para montar um eixo do zero, use o **SCA2C19**, que está sem pneus: vincule na **311** e depois clique na **321**, que passa a oferecer só pneus da mesma medida.

   ![Substituição de pneu listando só pneus da medida do eixo](docs/images/substituicao-de-pneu.jpg)

5. **Ordens de serviço → OS #1**: fechada automaticamente quando todos os itens foram resolvidos, com custos de produtos, serviços e mão de obra. Use **Abrir OS** em um veículo para fazer o ciclo completo.

   ![OS fechada automaticamente com custos consolidados](docs/images/os-fechada.jpg)

6. **No celular** (ou com a janela estreita): menu em gaveta, tabelas em cartões e o diagrama ajustado à tela.

   <img src="docs/images/celular-diagrama.jpg" alt="Diagrama de pneus no celular" width="300">

7. **API**: Swagger em **http://localhost:8080/swagger-ui.html**, com as respostas de erro de cada operação documentadas (schema `Problem`).

## Caminho escolhido

**Java + React + Flutter**: API REST em Java 21/Spring Boot consumida por dois clients com as mesmas funcionalidades:
- **React + TypeScript** (web, `web/`);
- **Flutter** (Android, iOS e Web, `mobile/`), na mesma identidade visual.

A stack completa (banco, API e os dois clients web) sobe com Docker Compose.

## Descrição do sistema e interpretação do domínio

- **Veículo**: identificado pela placa (padrão antigo ou Mercosul). Tem marca, modelo, tipo, ano de fabricação/modelo, quilometragem, status e fotos de registro. O **tipo** (Truck, Toco, Carreta, Van, Ônibus) define o **diagrama de pneus**: eixos dianteiros/traseiros, lados e rodado simples/duplo.
- **Posição de pneu**: segue a convenção da imagem do enunciado, `EIXO + LADO + ÍNDICE` (ex.: `111` = eixo 1, esquerdo, externo; `212` = eixo 2, esquerdo, interno).
- **Pneu**: rastreado pelo número de fogo, com marca, dimensão (`295/80 R22.5`), custo, status e pressão (atual com data de medição e recomendada).
- **Vínculo**: aplica um pneu **disponível** em uma posição **livre** do diagrama. Um veículo não pode ter dois pneus na mesma posição; a regra é garantida no domínio e no banco. Pneus do mesmo eixo têm a mesma medida, e os dois lados do eixo, a mesma quantidade de pneus: o eixo é montado um lado por vez, mas um desvínculo não pode deixar um lado com menos pneus (a troca é feita pela substituição). O vínculo guarda histórico, e ao desvincular ou substituir o usuário escolhe o destino do pneu (estoque, análise ou descarte).
- **OS Avulsa**: aberta para um veículo registrando a km (que atualiza o odômetro). Pode ser **interna** (responsável) ou **externa** (fornecedor com CNPJ), e tem itens com prioridade. Ao resolver um item registram-se serviços do catálogo, produtos do estoque (com baixa e custo congelado), mão de obra e observações. **Quando todos os itens estão resolvidos, a OS fecha automaticamente.** Os custos são detalhados por item e consolidados. Anexos (foto/PDF/vídeo) podem ser enviados inclusive após o fechamento.

Regras completas e onde cada uma é garantida/testada: [`docs/business-rules.md`](docs/business-rules.md). As interpretações de pontos não explícitos estão no [ADR-012](docs/decisions.md#adr-012--interpretações-de-regras-não-explícitas-no-enunciado).

## Endpoints

Base `/api/v1`. Todos (exceto login) exigem `Authorization: Bearer <token>`. Documentação interativa: **Swagger UI** em `http://localhost:8080/swagger-ui.html`.

### Obrigatórios (6)

| Método | Rota | Descrição |
|---|---|---|
| GET | `/vehicles` | Lista veículos **sem** os pneus (paginação, busca, filtro por status/tipo, ordenação) |
| GET | `/vehicles/{id}` | Veículo completo com **pneus aplicados e posições** do diagrama (e fotos) |
| POST | `/vehicles` | Insere veículo |
| POST | `/tires` | Insere pneu (entra no estoque como disponível) |
| POST | `/vehicles/{id}/tires` | Vincula pneu a uma posição (posição deve existir e estar livre; pneu disponível; mesma medida dos pneus do eixo) |
| DELETE | `/vehicles/{id}/tires/{tireId}?destination=` | Desvincula pneu (destino: `AVAILABLE`, `UNDER_ANALYSIS`, `DISCARDED`); não pode deixar um lado do eixo com menos pneus que o outro |

### Propostos — Ordem de Serviço Avulsa (7)

| Método | Rota | Por quê |
|---|---|---|
| POST | `/service-orders` | Abrir a OS para um veículo com km, tipo de execução (responsável/fornecedor) e itens: é a origem do fluxo |
| GET | `/service-orders` | Acompanhar OS por status, veículo e tipo de execução, com custo total e itens pendentes |
| GET | `/service-orders/{id}` | Ver itens, serviços, produtos, custos consolidados e anexos |
| POST | `/service-orders/{id}/items` | Registrar problemas descobertos durante a execução (somente OS aberta) |
| POST | `/service-orders/{id}/items/{itemId}/resolution` | Resolver item com serviços, produtos do estoque (baixa) e mão de obra; **fecha a OS automaticamente** no último item |
| POST | `/service-orders/{id}/attachments` | Anexar foto, PDF ou vídeo (à OS ou a um item) como comprovação |
| GET | `/service-orders/{id}/attachments/{attachmentId}/content` | Baixar o anexo com segurança |

### Suporte (necessários ao funcionamento)

| Método | Rota | Por quê |
|---|---|---|
| POST | `/auth/login` · GET `/auth/me` | Autenticação JWT e validação da sessão |
| GET | `/vehicle-types` | Tipos e diagramas para cadastrar veículos e escolher posições |
| PUT | `/vehicles/{id}` | Corrigir cadastro, ativar/inativar, atualizar km (nunca diminui) |
| POST | `/vehicles/{id}/tires/{tireId}/replacement` | Substituir o pneu de uma posição por outro numa operação só, sem desbalancear o eixo |
| POST | `/vehicles/{id}/photos` · GET `/vehicles/{id}/photos/{photoId}/content` | Fotos de registro do veículo |
| GET | `/tires` · `/tires/{id}` | Estoque, escolha de pneu para vincular (filtro por medida: `width`, `aspectRatio`, `rim`), histórico de aplicações |
| PUT | `/tires/{id}` | Corrigir cadastro do pneu |
| PATCH | `/tires/{id}/pressure` | Registrar medição de pressão |
| PATCH | `/tires/{id}/status` | Movimentar pneu fora do veículo (disponível ↔ análise → descarte) |
| GET/POST | `/products` | Produtos do estoque usados na OS |
| GET | `/service-types` | Catálogo de serviços (troca de óleo, alinhamento...) |
| GET/POST | `/suppliers` | Fornecedores (CNPJ validado) para OS externa |
| GET/POST | `/collaborators` | Responsáveis por OS interna |

Total: **32 operações**, todas consumidas pelo client (mapa em [`docs/architecture.md` §5](docs/architecture.md)). Listagens aceitam `page`, `size` (≤ 100), `sort` e `direction`. Erros seguem RFC 7807 com `code` estável (ex.: `POSITION_OCCUPIED`), documentados no Swagger (schema `Problem`); `sort` fora da lista permitida responde 400 `INVALID_SORT`. As buscas ignoram maiúsculas e acentos ("joao" encontra "João"). Registro inexistente responde 404 com o código do recurso (ex.: `VEHICLE_NOT_FOUND`).

## Tecnologias e arquitetura

| Camada | Stack |
|---|---|
| API | Java 21, Spring Boot 4.1 (Spring Framework 7, Jackson 3), Spring Web MVC, Spring Data JPA (Specifications), Spring Security + OAuth2 Resource Server (JWT HS256), Bean Validation, Flyway, PostgreSQL 16, springdoc-openapi, JaCoCo |
| Web | React 18, TypeScript (strict), Vite 6, React Router 7 (rotas lazy), TanStack Query, Zustand, React Hook Form + Zod 4, Axios, CSS Modules + design system próprio, lucide-react, fontes Prompt e Figtree self-hosted |
| Mobile | Flutter 3.47 (Dart 3.13), Riverpod 3 (MVVM: providers de consulta + ViewModels de ação), go_router (mesmas rotas do React, filtros na URL), Dio, flutter_secure_storage, file_picker/file_saver, design system próprio com os mesmos tokens e fontes |
| Testes | JUnit 5, Mockito, AssertJ, MockMvc, PostgreSQL embarcado (zonky), Vitest, Testing Library, MSW, Playwright, flutter_test (API em memória) e integration_test (emulador contra a API real) |
| Infra | Docker Compose (PostgreSQL + API + dois nginx, um para cada client web, com proxy de `/api`), GitHub Actions, hooks git |

- **API em arquitetura limpa** (`domain` puro → `application` → `infrastructure`/`web`), regras críticas duplicadas no banco (CHECK, índices únicos parciais), lock otimista e erros padronizados.
- **Client** organizado por features, com design system fiel ao manual da Prolog (azul `#0439D3`, azul-marinho, destaque `#00EFFF`, padrões de chevrons e quadrados arredondados). Responsivo de 360px ao desktop: tabelas viram cartões, o menu vira gaveta e os modais viram bottom sheet.
- **Segurança**: JWT obrigatório, BCrypt, rate limit no login, uploads validados pelo conteúdo, CSP e headers de segurança, segredos via ambiente.

Detalhes: [`docs/architecture.md`](docs/architecture.md) · decisões: [`docs/decisions.md`](docs/decisions.md) · harness: [`AGENTS.md`](AGENTS.md).

## Get Started

### Opção 1: Docker (recomendado)

Pré-requisito: Docker com Compose v2.

```bash
docker compose up -d --build
```

| Serviço | URL |
|---|---|
| Aplicação web (React) | http://localhost:3000 |
| Aplicação Flutter (Web) | http://localhost:3001 |
| Swagger UI | http://localhost:8080/swagger-ui.html |
| PostgreSQL | `localhost:5432` (fleet/fleet) |

Login de avaliação: **`admin` / `Prolog@2026`**. Para trocar credenciais, segredo JWT e portas, copie `.env.example` para `.env`. A senha do admin segue `APP_ADMIN_PASSWORD`: alterá-la e reiniciar a API troca a senha, mesmo com o banco já criado.

> **Porta ocupada** ("ports are not available" / "Only one usage of each socket address"): outro processo já usa a porta, por exemplo a API rodando pela Opção 2 ou um PostgreSQL local. Encerre esse processo ou troque a porta do host: `API_PORT=8081 docker compose up -d` (o mesmo vale para `WEB_PORT` e `DB_PORT`). A aplicação web continua funcionando, porque o nginx fala com a API pela rede interna do Compose; só o endereço do Swagger muda.

O banco já sobe **populado com dados mockados**:
- 8 veículos de todos os tipos, incluindo um inativo;
- 40 pneus em todos os status, com vínculos e histórico;
- 5 OS (abertas e fechadas, internas e externas);
- produtos, fornecedores e colaboradores.

Para subir sem os dados de demonstração, use `FLYWAY_LOCATIONS=classpath:db/migration`. Para recomeçar do zero:

```bash
docker compose down -v
```

### Opção 2: sem Docker (desenvolvimento)

Pré-requisitos: JDK 21+, Maven 3.9+, Node 22+ (a CI e o Docker usam o Node 24 LTS).

```bash
cd api && mvn spring-boot:test-run -Dspring-boot.run.main-class=com.prolog.fleet.LocalDevApplication
```

Esse comando sobe a API em `:8080` com um PostgreSQL real embarcado, migrations e seed, e recria os dados a cada execução. Em outro terminal:

```bash
cd web && npm ci && npm run dev
```

Acesse http://localhost:5173 (o Vite faz proxy de `/api` para `:8080`).

**App Flutter no Android** (emulador, com a API do Docker ou da Opção 2 em `:8080`). Pré-requisito: Flutter 3.47.9.

```bash
cd mobile && flutter pub get && flutter run -d emulator-5554
```

No emulador, o app chama a API em `10.0.2.2:8080`. Em aparelho físico ou outro endereço, passe `--dart-define=API_BASE_URL=http://<ip>:8080/api/v1`. HTTP sem TLS só é aceito no build de desenvolvimento. O iOS está configurado, mas precisa de um Mac para compilar. Para usar um PostgreSQL próprio, rode `mvn spring-boot:run` com as variáveis `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, `APP_JWT_SECRET`, `APP_ADMIN_USERNAME` e `APP_ADMIN_PASSWORD`.

## Testes

| Suíte | Comando | Cobertura |
|---|---|---|
| API: unitários + integração | `cd api && mvn verify` | **106 testes**: 76 unitários (regras de domínio, casos de uso com Mockito, validação de arquivos) e 30 de integração (todos os endpoints via MockMvc contra PostgreSQL real com migrations + seed; segurança: 401, 429, CORS e headers; mensagens sempre em PT-BR; resoluções simultâneas da mesma OS; busca sem acento; erros documentados no OpenAPI). JaCoCo ≈ **94% instruções / 80% branches**, relatório em `api/target/site/jacoco/index.html` |
| Web: componentes + integração | `cd web && npm test` (cobertura: `npm run test:coverage`) | **42 testes** (≈ 80% das linhas): design system (Button, Field, Modal, DataTable, Pagination, FileDropzone, Combobox com teclado/ARIA), diagrama de pneus e fluxos com API mockada via MSW (login, sessão expirada, listagem/filtro/erro, validação de formulários, vínculo de pneu com medida do eixo, desvínculo bloqueado quando desbalanceia o eixo e substituição de pneu, tipo exibido na edição do veículo, registro inexistente sem "tentar novamente", abertura e resolução de OS com fechamento automático, resolução de itens seguidos sem herdar dados; pneus: lista com filtros, cadastro com conflito de número de fogo, pressão, movimentação e medida travada em uso; cadastros: fornecedor com CNPJ inválido e duplicado, produto e colaborador) |
| E2E | stack no ar e então `cd web && npx playwright install chromium && npm run e2e` (Docker: `E2E_BASE_URL=http://localhost:3000`) | **7 cenários** contra a API real, em desktop e Pixel 7: rotas protegidas; cadastro de veículo e pneu; placa duplicada; vincular/desvincular pelo diagrama; OS do início ao fechamento automático com anexo; validação de CNPJ; responsividade sem rolagem horizontal; menu em gaveta |
| Mobile (Flutter): unitários + widgets | `cd mobile && flutter test` | **24 testes**: validações e regras do eixo espelhadas da API, formatação pt-BR, contrato de erro e política de nova tentativa; fluxos com a API em memória (login, vínculo com medida do eixo, desvínculo bloqueado e substituição, veículo/OS inexistente, tipo exibido na edição, resolução de itens com fechamento automático, CNPJ inválido, menu em gaveta no celular, diagrama em 360 px, seletor com busca e teclado aberto) |
| Mobile (Flutter): E2E no emulador | stack no ar, emulador aberto e então `cd mobile && flutter test integration_test -d emulator-5554` | **5 blocos** contra a API real, no celular: autenticação, navegação e páginas inexistentes; cadastros de apoio (CNPJ, produto, colaborador); pneus (validações, conflito, pressão, movimentação, descarte); veículos (validações, placa duplicada, medida e lados do eixo, substituição, fotos, edição com km e tipo travado); OS (abertura interna/externa, km, itens, estoque, prévia de custo, fechamento automático, anexo e download). Cada execução cria os próprios dados |
| Tudo (exceto E2E) | `./scripts/verify.sh` ou `scripts\verify.ps1` | — |

A pipeline em `.github/workflows/ci.yml` roda as suítes da API, da web e do Flutter (análise, testes e build Web e Android) e, em seguida, sobe o `docker compose` e executa o E2E nele.

## IA e harness

O projeto foi construído com **Claude Code** em abordagem agentic:
1. Leitura do enunciado e do manual de marca (cores extraídas do Figma).
2. Spec escrita antes do código.
3. Implementação por camadas, com testes e validação visual a cada etapa.
4. Revisões pós-entrega pedidas pelo candidato: melhorias, duas regras de negócio novas (medida única por eixo e lados do eixo com a mesma quantidade de pneus), validações completas e o client Flutter.

Os papéis estão separados em [`docs/ai-usage.md`](docs/ai-usage.md). O candidato definiu escopo e restrições, pediu revisões e decidiu o que implementar; o agente planejou, implementou, testou e documentou. O mesmo documento traz os pedidos do candidato em ordem, com trechos literais, os erros da IA e quem os detectou.

O harness é agnóstico de ferramenta:
- [`AGENTS.md`](AGENTS.md) é a fonte única. `CLAUDE.md`, `GEMINI.md`, `.cursor/rules` e `.github/copilot-instructions.md` apenas apontam para ele.
- [`docs/architecture.md`](docs/architecture.md), [`docs/domain.md`](docs/domain.md), [`docs/business-rules.md`](docs/business-rules.md), [`docs/spec.md`](docs/spec.md), [`docs/decisions.md`](docs/decisions.md), [`docs/ai-usage.md`](docs/ai-usage.md) e [`docs/memory.md`](docs/memory.md) (memória de armadilhas conhecidas).
- [`.agents/skills`](.agents/skills): procedimentos reutilizáveis (novo endpoint, nova tela, migration, verificação).
- [`.agents/agents`](.agents/agents): revisores especializados de back-end, front-end, segurança e documentação.
- Automação de qualidade: `scripts/verify.*`, hook `pre-commit` (ative com `git config core.hooksPath .githooks`), CI com `npm audit` (bloqueante nas dependências de produção, informativo nas de desenvolvimento) e revisão de dependências em PRs, e Dependabot semanal (Maven, npm, Docker e Actions).
