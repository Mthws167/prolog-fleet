# Memória do projeto (gestão de contexto para agentes)

Fatos não óbvios aprendidos durante o desenvolvimento. **Leia antes de depurar** e **acrescente** uma linha ao resolver algo que custou investigação (data, sintoma, causa, solução). Mantenha curto: o que já está no código ou nos ADRs não entra aqui.

| Data | Sintoma | Causa | Solução |
|---|---|---|---|
| 2026-11-16 | Contexto Spring não sobe nos testes: "Schema-validation: wrong column type" | `ddl-auto=validate` compara tipos JDBC exatos (`CHAR` × `VARCHAR`, `SMALLINT` × `INTEGER`) | Use `VARCHAR`/`INTEGER` no SQL para campos `String`/`int` |
| 2026-11-16 | Flyway falha no seed com "timestamptz mas expressão é text" | Literais em `UNION ALL` são resolvidos como `text` | Cast explícito (`'...'::timestamptz`) |
| 2026-11-16 | Resposta de erro sem `code`/`errors` | `spring.mvc.problemdetails.enabled=true` registra um handler que tem precedência sobre o nosso | Manter desligado; tudo passa pelo `GlobalExceptionHandler` |
| 2026-11-16 | Testes de integração: `MissingProviderDependencyException` | zonky precisa da dependência `io.zonky.test:embedded-postgres` explícita | Já está no `pom.xml` |
| 2026-11-16 | Erro "Ano modelo..." não aparece junto com outros erros | Zod só executa `superRefine` quando o objeto base é válido | Comportamento esperado; testes cobrem em duas etapas |
| 2026-11-16 | `getByLabel('Modelo', { exact: true })` não encontra campo | O texto do `<label>` inclui o asterisco de obrigatório (`Modelo *`) | Use regex ancorada (`/^Modelo/`) ou `getByRole(..., { name })` |
| 2026-11-16 | Shell do agente quebra heredoc com apóstrofo | Limitação do executor de comandos no Windows | Gerar arquivos com a ferramenta de escrita (não com heredoc) |
| 2026-11-16 | Após atualizar o React Router 7, testes falham com `ERR_MODULE_NOT_FOUND` em `set-cookie-parser` | Dependência aninhada em `node_modules/react-router/node_modules` gera caminho > 260 caracteres no Windows (MAX_PATH) | MSW fixado em 2.13.3 (mesma versão major do `set-cookie-parser`) e lockfile com o pacote na raiz |
| 2026-11-16 | Zod 4: `errorMap`/`required_error` não existem; erros de campo tipados como `any` | API de erros mudou para `{ error }`; `z.preprocess` tem entrada `unknown` | Use `numberField` (união string/number → transform → pipe) e `useForm<z.input, unknown, z.output>` |
| 2026-11-16 | Boot 4: `AutoConfigureMockMvc` e `ObjectMapper` não encontrados | Testes MVC movidos para `org.springframework.boot.webmvc.test.autoconfigure` (starter `spring-boot-starter-webmvc-test`); Jackson 3 usa o pacote `tools.jackson` | Imports atualizados; helpers de teste usam `AbstractMockHttpServletRequestBuilder<?>` (multipart não estende mais o builder comum) |
| 2026-11-16 | Mensagem de validação em inglês para alguns clients | O Bean Validation usa o `Accept-Language` da requisição | Locale fixo `pt_BR` (ADR-020) |
| 2026-11-16 | Login retorna 429 em execuções repetidas de E2E | Rate limit (10/min por IP) | Aguardar 1 min ou subir com `APP_LOGIN_MAX_ATTEMPTS` maior |
| 2026-11-16 | API local não sobe: "Port 8080 was already in use" | Encerrar o `mvn spring-boot:test-run` não encerra o processo Java filho (`LocalDevApplication`) | Encerrar o `java.exe` que escuta a 8080 antes de subir de novo |
| 2026-11-17 | `docker compose up`: "ports are not available ... 0.0.0.0:8080" | A API local da Opção 2 (`spring-boot:test-run`) ainda escutava a 8080 | Encerrar o processo (inclusive o PostgreSQL embarcado na 54329) ou subir com `API_PORT=8081` |
| 2026-11-17 | Container web sempre `unhealthy`; E2E da CI falha no `docker compose up --wait` | No Alpine, `localhost` resolve primeiro para `::1` e o nginx escuta só em IPv4 | Usar `127.0.0.1` nos healthchecks |
| 2026-11-17 | Contagem de testes maior que a esperada depois de apagar um teste | A classe compilada antiga fica em `target/test-classes` e o Surefire a executa | `mvn clean verify` |
| 2026-11-17 | Ao resolver um item com serviço/produto, o modal do item seguinte somava o custo anterior e não enviava | Formulário reaproveitado entre itens com `reset()` mantinha a linha anterior nos valores (só no build de produção; jsdom não reproduz) | Remontar o formulário por item (`key`); cobrir com E2E, que roda no navegador real |
| 2026-11-17 | Cabeçalho de segurança duplicado em `/api/` e ausente no HTML | `add_header` no `server` é herdado por `location` sem `add_header` próprio e ignorado nas que têm | Declarar em `security-headers.conf` e incluir só nas `location` do SPA |
| 2026-11-17 | Schema adicionado ao bean `OpenAPI` some do `/v3/api-docs` | O springdoc recria os schemas ao gerar o documento | Registrar schemas dentro de um `OpenApiCustomizer` |
| 2026-11-17 | `eslint-plugin-react-refresh` 0.5 aponta `lazy()` no router | O arquivo exportava a tabela de rotas junto com componentes | Páginas lazy ficam em `app/pages.ts`, que só exporta componentes |
| 2026-11-17 | `npm audit --audit-level=high` falha sem nenhuma mudança no projeto | Advisory novo (GHSA-fc5q-39xc-vjpf, picomatch ≤ 4.0.7) sem versão corrigida, só em ferramentas de build/lint | CI bloqueia só dependências de produção (`--omit=dev`); a auditoria completa segue no log, sem bloquear |
| 2026-11-17 | 404 com `code` `VEÍCULO_NOT_FOUND` / `ORDEM DE SERVIÇO_NOT_FOUND` | `NotFoundException` montava o código com `toUpperCase()` do nome em português | Código vem de `NotFoundException.Resource` (`VEHICLE_NOT_FOUND`...); teste garante `[A-Z_]+_NOT_FOUND` |
| 2026-11-17 | Edição do veículo mostra "Selecione" no tipo, mas salva o tipo certo | `reset()` rodava antes de as opções do `<select>` existirem (tipos chegam depois do veículo) | Valores iniciais no `useForm` e `reset` de novo quando os tipos carregam |
