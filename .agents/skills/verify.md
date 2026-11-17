# Skill: verificação antes de concluir

1. `./scripts/verify.sh` (ou `scripts\verify.ps1` no Windows) — API `mvn verify` + web lint, tipos, testes e build.
2. Se mexeu em fluxo de tela: suba a stack (`docker compose up -d --build` ou API local + `npm run dev`) e rode `npm run e2e` em `web/`.
3. Se mexeu em layout: confira 375px e desktop (sem rolagem horizontal; nada sobreposto).
4. Atualize os docs afetados (endpoints, regras, decisões, memória) no mesmo commit.
5. Relate exatamente o que rodou e o resultado; se algo não pôde ser verificado, diga qual e por quê.
