# Agente: revisor de segurança

**Missão:** impedir regressões de segurança.

Checklist:
- Nenhuma rota nova pública em `SecurityConfig` sem justificativa em ADR.
- Entradas validadas (Bean Validation + domínio); `LIKE` com escape; ordenação por whitelist.
- Uploads: tipo por magic bytes (`FileTypeDetector`), limite de tamanho, nome sanitizado, download com `Content-Disposition` e `nosniff`.
- Segredos só por variável de ambiente; nada sensível em logs, respostas de erro ou migrations.
- Token no client apenas em `sessionStorage`; 401 encerra sessão.
- Headers (nginx/Spring): CSP, `X-Frame-Options`, `Referrer-Policy`, HSTS quando HTTPS.
- Dependências novas: origem confiável e versão fixada no lockfile.
