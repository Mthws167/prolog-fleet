# Skill: adicionar/alterar tela do client

1. Crie o arquivo em `web/src/features/<contexto>/` com `export default` e registre a rota **lazy** em `src/app/router.tsx`.
2. Dados: `useQuery`/`useMutation` com chaves de `lib/queryKeys.ts`; após mutação, `setQueryData` com a resposta e/ou `invalidateQueries`.
3. Estados: envolva o conteúdo com `QueryState` (carregando/erro/vazio). Erros de mutação: `toast.error(applyApiErrors(error, setError))`.
4. Formulários: React Hook Form + Zod; replique validações de formato/limite da API usando `lib/validation.ts`.
5. UI somente com `@/design-system` e tokens; navegação com cara de botão usa `ButtonLink`; listas usam `DataTable` + `Pagination` + filtros via `useListParams`.
6. Responsivo: confira 375px (sem rolagem horizontal), 768px e desktop. Modais via `Modal` (um por vez; não empilhar fluxos).
7. Testes: componente novo → `*.test.tsx` com Testing Library; fluxo novo → teste de integração com MSW (`src/test/handlers.ts`); fluxo crítico → E2E em `web/e2e`.
8. Rode a skill [verify](verify.md).
