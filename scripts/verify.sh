#!/usr/bin/env bash
# Verificação completa antes de entregar/commitar: API (testes + cobertura) e web (lint, tipos, testes, build).
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> API: mvn verify"
(cd api && mvn -B -q verify)

echo "==> Web: lint, typecheck, testes e build"
(cd web && npm run -s lint && npm run -s typecheck && npm run -s test && npm run -s build)

echo "OK: todas as verificações passaram"
