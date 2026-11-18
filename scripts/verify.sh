#!/usr/bin/env bash
# Verificação completa antes de entregar/commitar: API (testes + cobertura), web (lint, tipos, testes, build)
# e mobile/Flutter (análise e testes; pulado se o SDK Flutter não estiver instalado).
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> API: mvn verify"
(cd api && mvn -B -q verify)

echo "==> Web: lint, typecheck, testes e build"
(cd web && npm run -s lint && npm run -s typecheck && npm run -s test && npm run -s build)

if command -v flutter >/dev/null 2>&1; then
  echo "==> Mobile (Flutter): analyze e testes"
  (cd mobile && flutter analyze && flutter test)
else
  echo "==> Mobile (Flutter): SDK não encontrado, etapa pulada (a CI roda)"
fi

echo "OK: todas as verificações passaram"
