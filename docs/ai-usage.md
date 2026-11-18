# Uso de IA — como o trabalho foi conduzido

## Divisão de papéis

| Quem | O que fez |
|---|---|
| **Candidato** (solicitante) | Definiu caminho, escopo e restrições; escolheu o que virava obrigatório; pediu revisões; decidiu o que implementar a partir delas; criou uma regra de negócio nova; rodou o Docker e reportou a falha. |
| **Agente** (Claude Code) | Leu o enunciado e o manual de marca, escreveu o plano, implementou API e client, escreveu os testes, validou no navegador, documentou e fez as correções técnicas. |

Este documento separa as duas coisas: a seção 2 traz os pedidos do candidato, e a seção 3 traz os princípios que o agente adotou por conta própria.

## 1. Ferramentas

| Ferramenta | Uso |
|---|---|
| **Claude Code** (app desktop, modelo Claude Opus) | Agente principal: leitura do desafio, extração da identidade visual do Figma (navegador embutido), plano, implementação, testes, documentação |
| Navegador embutido do Claude Code | Ler o enunciado (Outline), percorrer o manual de marca no Figma e validar telas no desktop e no celular |
| Maven, npm, Vitest, Playwright, Docker | Validação automatizada de tudo o que foi gerado |

## 2. Pedidos do candidato, em ordem

Trechos entre aspas são literais.

| # | Pedido | Efeito no projeto |
|---|---|---|
| 1 | Verificar se o agente consegue acessar o enunciado (Outline). | O agente leu o documento inteiro antes de qualquer decisão. |
| 2 | **Prompt principal.** "monte um plano passo a passo detalhado [...] Após definir esse plano, deve executá-lo"; Java + React, "seguindo boas práticas de desenvolvimento de software e arquitetura limpa"; estilo baseado no branding da Prolog no Figma; client "componentizado, responsivo para qualquer dispositivo sem quebra de componentes criados, sem fluxos passando por cima do outro ou incoerentes"; API que "não deve se prender a apenas os 9 endpoints", "mantendo a segurança completa da API"; "Os Opcionais da Parte 1 e da Parte 2A são agora obrigatórios"; dados mockados ao subir pelo Docker; diferenciais obrigatórios, exceto 3 stacks e design system Flutter; "Não gere informações desnecessárias e não invente regras de negócios não aplicaveis"; "faça por etapas(back e front) e validando cada parte"; PDF explicando cada decisão. | `spec.md` com etapas e prioridade (API antes do client); seed no Flyway; segurança (ADR-005 a ADR-007); interpretações de regra isoladas no ADR-012; validação de responsividade medindo rolagem horizontal; PDF de decisões. |
| 3 | "Agora não" ao commit proposto pelo agente. | O desenvolvimento seguiu sem git (ver seção 8). |
| 4 | Projeto em ZIP para rodar localmente. | ZIP sem `node_modules`/`target`, verificado após cada entrega. |
| 5 | "A pasta docs é necessária?" e "tudo dentro do docs faz parte do harness? se sim porque?" | O agente relacionou cada documento a um entregável obrigatório do enunciado; a pasta foi mantida. |
| 6 | "remova o pdf do projeto" | PDF removido; as decisões ficam só em `decisions.md`. |
| 7 | "realize teste no projeto integralmente para validar o projeto e retorne o que posso fazer de possíveis melhorias dentro do escopo na visão de um Desenvolvedor Full Stack pleno" | Revisão pós-entrega (seção 5) e lista de melhorias por prioridade. |
| 8 | "Sim, implementar" (prioridade alta). | Só os itens de prioridade alta entraram (ADR-018 a ADR-020); os de prioridade média e baixa ficaram registrados, sem implementação. |
| 9 | "No diagrama de pneus não pode permitir que no mesmo eixo tenha pneus de medidas diferentes, corrija para que quando selecionar um dos pneus automaticamente as opções do mesmo eixo sejam limitadas a medida do selecionado" | Regra nova no domínio e filtro no modal (ADR-021, regras P11 e P12). |
| 10 | Rodou `docker compose up` e enviou o erro "ports are not available ... 8080". | Causa encontrada (seção 4); Docker validado com E2E 7/7; nota de porta ocupada no README. |
| 11 | Pediu uma avaliação da entrega "como um profissional qualificado para a avaliação deste teste". | A avaliação apontou que a versão anterior deste documento atribuía ao candidato instruções que eram do agente; a pedido do candidato, o documento foi reescrito. |
| 12 | "faça o git init e o primeiro commit neste github [...] ainda não precisa compartilhar com outros usuários e deixe privado" | Repositório privado com o commit da entrega; `.gitattributes` para manter LF (scripts dos containers) e permissão de execução nos scripts. |
| 13 | "Faça uma varredura no projeto e encontre possíveis bugs ou falhas evidentes ou realmente importantes [...] não invente repostas caso não tenha esses bugs ou falhas" | Cada achado foi provado (teste, log da CI do GitHub ou reprodução); 4 problemas reais (seção 4). |
| 14 | "Sim, corrigir" | Correções da seção 4 e ADR-022, revalidadas com a suíte da API, `docker compose up --wait` e E2E contra o Docker. |
| 15 | "Rode o projeto localmente via docker e faça a validação/teste E2E do projeto pelo chrome" | Validação manual de todos os fluxos no Chrome contra o Docker; 1 bug encontrado no client (seção 4). |
| 16 | "Sim, corrigir" | Modal de resolução corrigido; teste reproduzido primeiro no E2E (falhou no build antigo) e revalidado no Chrome. |
| 17 | Pediu uma avaliação do que ainda melhoraria o projeto "considerando que é um teste para vaga". | Lista priorizada por impacto na avaliação, sem regras novas. |
| 18 | "Implemente apenas as recomendações 1,2,3 e o 3 primieros de Prioridade média e o ultimo da lista" | PRs do Dependabot triados, Node e actions atualizados, README com tour e capturas, busca sem acento, erros no Swagger, `sort` → 400, cabeçalhos numa fonte só e 8 testes novos no client (ADR-023 e ADR-024). |
| 19 | "Bloquear só produção" (escolha sobre o advisory do picomatch, que a CI barraria) | A auditoria do npm na CI bloqueia só as dependências de produção; a completa continua no log. O agente tinha tentado essa mudança antes e o controle de permissões barrou: a decisão ficou com o candidato. |
| 20 | "se existir pneu de um lado do eixo deve ser obrigatório ter pneu do outro lado" | Antes de implementar, o agente perguntou o que o pedido não definia: como montar um eixo vazio, como trocar um pneu e o que vale no rodado duplo. |
| 21 | Respostas: "Um lado por vez", "Só substituir", "Mesma quantidade", "Completar o eixo 3" | Desvínculo bloqueado quando desbalanceia o eixo, endpoint e modal de substituição, seed completando o eixo 3 do QWE4F56 (ADR-025, regras P13 e P14). |
| 22 | "realize teste no projeto integralmente para validar o projeto pelo chrome, seja swagger e pelo client" | As 32 operações executadas pelo próprio Swagger UI e todas as telas no Chrome contra o Docker. Achados: código de 404 derivado do nome em português (`VEÍCULO_NOT_FOUND`, `ORDEM DE SERVIÇO_NOT_FOUND`), tipo aparecendo como "Selecione" na edição do veículo, "Tentar novamente" em registro inexistente e um exemplo de busca falso no README. |
| 23 | "Sim, corrigir" | Códigos `<RECURSO>_NOT_FOUND` estáveis, formulário reaplicado quando os tipos carregam (teste falha no código antigo), estado "não encontrado" com link de volta e exemplo de busca corrigido. |
| 24 | Pediu uma projeção de como os avaliadores do teste veriam o projeto. | O ponto mais visível para os perfis Flutter era a ausência do client Flutter. |
| 25 | "Adicione o projeto flutter com todas as funcionalidades presentes no projeto rect" e itens que faltavam no PDF de entrevista | O agente perguntou o que era decisão do candidato: atualizar o SDK global ("Atualizar o global"), alvos ("Android + iOS + Web") e arquitetura ("Riverpod + MVVM"). Resultado no ADR-026; validado com testes, Docker, Chrome e emulador Android. |
| 26 | "faça um teste E2E no projeto Flutter verificando todos os caminhos e validando se está de acordo com o escopo passado" | E2E em 5 blocos no emulador contra a API real. Achou dois bugs do app (seletor com busca: `setState` com Future e estouro de altura com o teclado aberto), corrigidos com testes que falham no código antigo. Os demais ajustes foram no próprio teste (teclado assíncrono no aparelho). |

## 3. Princípios que o agente adotou a partir dos pedidos

Estes princípios **não foram ditados pelo candidato**. São a forma como o agente traduziu os pedidos da seção 2 e o enunciado em regras de trabalho, registradas também no `AGENTS.md`.

| Princípio | De onde veio |
|---|---|
| Toda regra vive no domínio e é testada; o client só replica validações para UX. | "arquitetura limpa" (pedido 2) e o requisito do enunciado de manter as regras na API |
| Regras críticas também no banco (CHECK, índices únicos parciais). | Requisito do enunciado: validações na API e no banco |
| Cada endpoint criado precisa ser consumido por alguma tela. | Item eliminatório do enunciado |
| Interpretações de regra vão para o ADR-012; o que não está no enunciado não vira regra. | "não invente regras de negócios não aplicaveis" (pedido 2) |

## 4. Onde a IA errou e como foi corrigido

| Problema | Quem detectou e como | Correção |
|---|---|---|
| Seed com tipo errado: literal em `UNION ALL` virou `text` para coluna `timestamptz` | Agente: teste de integração contra PostgreSQL real falhou no Flyway | Cast explícito `::timestamptz` |
| Entidade × schema divergentes (`CHAR(14)` × `String`, `SMALLINT` × `int`) | Agente: `ddl-auto=validate` derrubou o contexto | Ajuste das colunas na migration (ainda não aplicada em nenhum ambiente) |
| Dois handlers de erro (Boot ProblemDetails × handler próprio) | Agente: teste esperava `code`/`errors` e recebeu o formato do Boot | Desligado `spring.mvc.problemdetails`, mantido um único formato (ADR-008) |
| Um adapter implementando duas portas com `findById` de retornos diferentes | Agente: erro de compilação | Um adapter por porta (também melhor para SRP) |
| `<Link><Button/></Link>` (HTML inválido: interativo dentro de interativo) | Agente: revisão do código gerado | Criado `ButtonLink` no design system |
| Padrão gráfico sobrepondo o título no login | Agente: inspeção visual no navegador | Padrão reposicionado |
| Validação condicional do Zod (`superRefine`) não roda se o objeto base é inválido | Agente: teste de formulário falhou | Teste reescrito em duas etapas, refletindo o comportamento real |
| Seletores ambíguos nos testes | Agente: falhas no Playwright e na Testing Library | Seletores por papel e nome exatos |
| Ordem de verificação no vínculo (pneu já aplicado → 409 antes do 422) | Agente: expectativa do teste divergente | Expectativa ajustada (conflito tem precedência) |
| Mensagens em inglês, seletores limitados a 100 registros, dependências vulneráveis | Agente, na revisão pedida pelo candidato (pedido 7) | Candidato aprovou a correção (pedido 8): ADR-018 a ADR-020 |
| Faltava a regra de medida única por eixo | **Candidato** (pedido 9) | ADR-021 |
| A medida de um pneu em uso podia ser editada, o que contornaria a regra do eixo | Agente, ao implementar o pedido 9 | Medida bloqueada enquanto o pneu está em uso (P12) |
| A API local deixada rodando pelo agente ocupou a porta 8080 e o `docker compose up` do candidato falhou | **Candidato**, ao subir o Docker (pedido 10) | Processo encerrado; nota de porta ocupada no README e em `memory.md` |
| Este documento atribuía ao candidato instruções que eram do agente | Agente, na avaliação pedida pelo candidato (pedido 11) | Documento reescrito com papéis e pedidos separados |
| O healthcheck do container web chamava `localhost`, que no Alpine resolve para IPv6, enquanto o nginx escuta só em IPv4: o container nunca ficava saudável e o E2E da CI falhou no commit entregue | Agente, no log da CI do GitHub, durante a varredura (pedido 13); reproduzido isoladamente | Healthcheck em `127.0.0.1`; `docker compose up --wait` com os três containers saudáveis |
| Resoluções simultâneas da mesma OS não se enxergavam: OS aberta com todos os itens resolvidos, ou item resolvido duas vezes | Agente, na varredura (pedido 13), com teste que força duas transações | OS bloqueada ao alterar itens (ADR-022); teste de regressão que falha sem o bloqueio |
| Trocar `APP_ADMIN_PASSWORD` não tinha efeito com o banco já criado, embora o README indicasse o `.env` para trocar credenciais | Agente, na varredura (pedido 13) | A subida sincroniza a senha com o ambiente; validado na stack Docker (senha nova aceita, antiga recusada) |
| O Dependabot abriu 19 PRs, vários com saltos major, todos com CI vermelha | Agente, na página de Actions do GitHub (pedido 13) | Saltos major de Maven e npm saem dos PRs automáticos; Docker e Actions seguem liberados |
| Depois de resolver um item com serviço ou produto, o modal do item seguinte herdava a linha anterior escondida: a prévia somava o custo antigo e o envio falhava sem mensagem | Agente, na validação manual no Chrome (pedido 15). O teste de integração (jsdom) não reproduzia; o E2E reordenado falhou no build antigo | Formulário remontado por item (`key`); E2E cobre a sequência e passa 7/7 |

## 5. Revisão pós-entrega (pedido 7)

O agente rodou todas as suítes e um roteiro exploratório contra a API em execução: token `alg=none` e adulterado, injeção em ordenação, curinga `%` na busca, upload disfarçado, anexo de 27 MB, CORS e concorrência (vínculos e resoluções simultâneos). Foram 25/27 verificações OK. As falhas (mensagens em inglês com `Accept-Language: en` e busca sensível a acento), o `npm audit` e o limite de 100 registros nos seletores viraram a lista de melhorias. O candidato escolheu implementar as de prioridade alta (ADR-018 a ADR-020); tudo foi revalidado com as suítes e o E2E.

## 6. Decisões técnicas do agente que valem destacar

- **Rejeitado:** H2 nos testes (não executa índices parciais nem CTEs com INSERT, daria falso positivo). Ficou o PostgreSQL embarcado (ADR-009).
- **Rejeitado:** regras plausíveis, mas fora do enunciado (bloquear OS de veículo inativo, compatibilidade de medida pneu × veículo, alertas de pressão). Ver ADR-012. A medida única por eixo só entrou quando o candidato a pediu (ADR-021).
- **Rejeitado:** credenciais do admin em migration. Ele é criado no boot a partir de variáveis de ambiente.
- **Rejeitado:** confiar no `Content-Type` do upload. A validação é pelo conteúdo (magic bytes).
- **Revisado:** `Year.now()` dentro do domínio foi trocado por relógio injetado (`Clock`), deixando os testes determinísticos.
- **Revisado:** hash fixo para o caminho de "usuário inexistente" foi trocado por hash gerado no boot com o mesmo custo do BCrypt real (tempo de resposta uniforme).

## 7. Como o resultado foi validado

| Verificação | Resultado |
|---|---|
| `mvn verify` (64 unitários + 28 de integração com PostgreSQL real) | 92/92 ✔ — cobertura JaCoCo ≈ 95% instruções / 80% branches |
| Smoke test HTTP na API rodando (login, listas, detalhe, 401, Swagger, rate limit 429) | ✔ |
| `npm run lint` (0 avisos), `npm run typecheck`, `npm run build` | ✔ |
| Vitest (componentes + integração com MSW) | 38/38 ✔ — cobertura ≈ 79% das linhas |
| Playwright contra a stack real (desktop + Pixel 7) | 7/7 ✔ |
| Inspeção visual (desktop e 375px) | ✔ |
| `docker compose up -d --build` | ✔ db, api e web saudáveis; Playwright 7/7 contra a stack Docker (`:3000`). A primeira tentativa falhou porque a API local ainda ocupava a porta 8080 (seção 4). Após a correção do healthcheck, `docker compose up --build --wait` (o mesmo comando da CI) sobe os três containers saudáveis e o E2E passa 7/7. |

## 8. Limitações desta evidência

- **Sem histórico git durante o desenvolvimento.** O candidato adiou o commit (pedido 3), então o repositório começa no estado entregue. Os pedidos e as correções estão registrados nas seções 2 e 4, e as mudanças posteriores ficam nos commits.
- **A maior parte da implementação e das correções técnicas foi feita pelo agente.** A condução do candidato aparece no escopo e nas restrições definidas, nas revisões pedidas, na escolha do que implementar e na regra de negócio que ele acrescentou.
