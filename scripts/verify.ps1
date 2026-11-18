# Verificação completa (Windows/PowerShell). Equivalente a scripts/verify.sh.
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

Write-Host '==> API: mvn verify'
Push-Location api; mvn -B -q verify; if ($LASTEXITCODE -ne 0) { exit 1 }; Pop-Location

Write-Host '==> Web: lint, typecheck, testes e build'
Push-Location web
foreach ($script in 'lint', 'typecheck', 'test', 'build') {
  npm run -s $script
  if ($LASTEXITCODE -ne 0) { exit 1 }
}
Pop-Location

if (Get-Command flutter -ErrorAction SilentlyContinue) {
  Write-Host '==> Mobile (Flutter): analyze e testes'
  Push-Location mobile
  flutter analyze; if ($LASTEXITCODE -ne 0) { exit 1 }
  flutter test; if ($LASTEXITCODE -ne 0) { exit 1 }
  Pop-Location
} else {
  Write-Host '==> Mobile (Flutter): SDK não encontrado, etapa pulada (a CI roda)'
}

Write-Host 'OK: todas as verificações passaram'
