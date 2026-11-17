# Skill: adicionar/alterar endpoint da API

1. **Regra primeiro:** se houver regra de negócio, implemente-a na entidade/value object em `domain/` e escreva o teste unitário em `src/test/java/.../domain`. Lance `BusinessRuleException`/`NotFoundException`/`ConflictException` com `code` UPPER_SNAKE_CASE.
2. **Porta:** se precisar de dados novos, adicione o método na interface de repositório do domínio (sem tipos do Spring).
3. **Caso de uso:** método em `application/<contexto>/*Service` com `@Transactional` (ou `readOnly = true`). Sem HTTP, sem JPA.
4. **Adapter:** implemente a porta em `infrastructure/persistence/adapter` (mapeamento domínio ↔ entidade). Ordenação sempre por whitelist (`SORTS`).
5. **Web:** DTO `record` com Bean Validation e mensagens em PT-BR; controller fino; `@Operation(summary=...)` para o Swagger; 201 + `Location` em criações.
6. **Teste de integração** em `src/test/java/.../web/*ApiTest` (estende `IntegrationTest`): caminho feliz + cada erro (400/404/409/422).
7. **Client:** função em `web/src/api/endpoints.ts`, tipo em `types.ts`, e uma tela que consuma o endpoint (todo endpoint precisa ser consumido).
8. **Docs:** tabela de endpoints no `README.md`, `docs/business-rules.md` (se houver regra) e `docs/architecture.md` §5.
9. Rode a skill [verify](verify.md).
