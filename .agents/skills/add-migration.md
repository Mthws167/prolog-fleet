# Skill: mudança de banco (Flyway)

1. **Nunca** edite uma migration já aplicada. Crie `api/src/main/resources/db/migration/V{próximo}__descricao_curta.sql`.
2. Toda regra crítica também no banco: `NOT NULL`, `CHECK`, `UNIQUE`, FKs e índices (inclusive parciais).
3. Use tipos compatíveis com as entidades (`VARCHAR` para `String`, `INTEGER` para `int`, `NUMERIC(p,s)` para `BigDecimal`, `TIMESTAMPTZ` para `Instant`) — `ddl-auto=validate` falha se divergir.
4. Atualize a entidade JPA e o mapeamento no adapter; se for dado de demonstração, use `db/seed` (mantendo coerência com as regras, ex.: pneus em uso = vínculos ativos).
5. Rode `cd api && mvn verify`: os testes de integração aplicam todas as migrations no PostgreSQL real.
6. Atualize `docs/architecture.md` (modelo relacional) se a estrutura mudar.
