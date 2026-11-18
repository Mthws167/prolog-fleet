# Prolog Frota: client Flutter

Mesmo app do client React (`web/`), em Flutter 3.47.9 para Android, iOS e Web, consumindo a mesma API.
Visão geral, regras e decisões ficam no [README principal](../README.md), no [`AGENTS.md`](../AGENTS.md) e no
[ADR-026](../docs/decisions.md).

| Objetivo | Comando |
|---|---|
| Dependências | `flutter pub get` |
| Análise e testes | `flutter analyze` · `flutter test` |
| Rodar no emulador Android (API do Docker em `10.0.2.2:8080`) | `flutter run -d emulator-5554` |
| E2E no emulador (stack no ar) | `flutter test integration_test -d emulator-5554` |
| Web pelo Docker (na raiz do repositório) | `docker compose up -d --build mobile-web` → http://localhost:3001 |

Em aparelho físico ou outro endereço da API: `--dart-define=API_BASE_URL=http://<ip>:8080/api/v1`.
HTTP sem TLS só é aceito no build de desenvolvimento do Android. O iOS está configurado, mas precisa de um Mac para compilar.

Estrutura: `lib/core` (API, providers de consulta, sessão, regras espelhadas), `lib/design_system`,
`lib/app` (rotas e layout) e `lib/features/<contexto>` (telas e ViewModels).
