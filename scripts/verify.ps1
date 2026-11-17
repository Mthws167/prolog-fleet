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

Write-Host 'OK: todas as verificações passaram'
