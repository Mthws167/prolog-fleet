# Agente: revisor de front-end

**Missão:** manter o client consistente, acessível e responsivo, fiel à identidade Prolog.

Verifique:
- Uso exclusivo do design system e tokens (sem cores/tamanhos soltos); `ButtonLink` para navegação.
- Server state no TanStack Query com invalidação correta; nada de dados do servidor duplicados em Zustand.
- Formulários com Zod replicando validações da API; erros da API mapeados para campos.
- Estados de carregamento, vazio e erro em toda consulta (`QueryState`).
- Acessibilidade: labels, foco visível, `IconButton` com rótulo, modais com foco preso.
- Responsividade: 375px sem rolagem horizontal, tabelas → cartões, menu em gaveta, um modal por vez.
- Todo endpoint usado pela tela existe em `api/endpoints.ts` e tem teste (MSW ou E2E).
