# .agents — skills e agentes reutilizáveis

Material **agnóstico de ferramenta** (Markdown puro) referenciado pelo `AGENTS.md`.

- `skills/`: procedimentos passo a passo para tarefas recorrentes. Siga a skill correspondente antes de improvisar.
- `agents/`: papéis especializados. Use-os como prompt de sistema/persona ao delegar uma revisão ou subtarefa (qualquer ferramenta que aceite instruções em texto).

| Skill | Quando usar |
|---|---|
| [add-endpoint](skills/add-endpoint.md) | Criar ou alterar um endpoint da API |
| [add-page](skills/add-page.md) | Criar ou alterar uma tela do client |
| [add-migration](skills/add-migration.md) | Qualquer mudança de schema ou dados de referência/seed |
| [verify](skills/verify.md) | Antes de declarar uma tarefa pronta |

| Agente | Papel |
|---|---|
| [backend-reviewer](agents/backend-reviewer.md) | Revisa camadas, regras de domínio, transações e testes da API |
| [frontend-reviewer](agents/frontend-reviewer.md) | Revisa design system, estado, acessibilidade e responsividade |
| [security-reviewer](agents/security-reviewer.md) | Revisa autenticação, entradas, uploads e exposição de dados |
| [docs-keeper](agents/docs-keeper.md) | Mantém o harness coerente com o código |
