# Gera o agente para Windows e o instalador (dist\britobackup-agent-setup.exe). Uso: .\packaging\windows\build.ps1 -Version 0.0.99
param([string]$Version = "0.0.0")
$ErrorActionPreference = "Stop"
$root = Resolve-Path "$PSScriptRoot\..\.."
Set-Location $root
New-Item -ItemType Directory -Force dist\windows | Out-Null
$env:CGO_ENABLED = "0"; $env:GOOS = "windows"; $env:GOARCH = "amd64"
# ícone e descrição dos executáveis (Programas e Recursos, Explorer, Gerenciador de Tarefas): os .syso do
# repositório já trazem o ícone; aqui eles ganham também a versão, que o Windows só mostra com o bloco de versão.
$num = ($Version -replace '[^0-9.].*$', '')
if ($num -match '^\d+(\.\d+){1,3}$') {
  $winres = @("--icon", "$root\packaging\windows\britobackup.ico", "--arch", "amd64", "--product-name", "BritoBackup", "--product-version", $num, "--file-version", $num, "--copyright", "Henrique Fagundes - Licença MIT")
  Push-Location cmd\agent
  go run github.com/tc-hib/go-winres@v0.3.3 simply @winres --manifest none --file-description "BritoBackup - Agente" --original-filename britobackup-agent.exe
  $rc = $LASTEXITCODE; Pop-Location
  if ($rc -ne 0) { throw "go-winres do agente falhou" }
  Push-Location cmd\britobackup-bandeja
  go run github.com/tc-hib/go-winres@v0.3.3 simply @winres --manifest gui --file-description "BritoBackup - Ícone na bandeja" --original-filename britobackup-bandeja.exe
  $rc = $LASTEXITCODE; Pop-Location
  if ($rc -ne 0) { throw "go-winres da bandeja falhou" }
  Push-Location cmd\britobackup-identidade
  go run github.com/tc-hib/go-winres@v0.3.3 simply @winres --manifest gui --file-description "BritoBackup - Identificação da máquina" --original-filename britobackup-identidade.exe
  $rc = $LASTEXITCODE; Pop-Location
  if ($rc -ne 0) { throw "go-winres da identidade falhou" }
}
go build -trimpath -ldflags "-s -w -X github.com/ryver/BritoBackup/internal/version.Version=$Version" -o dist\windows\britobackup-agent.exe .\cmd\agent
if ($LASTEXITCODE -ne 0) { throw "go build falhou" }
go build -trimpath -ldflags "-s -w -H windowsgui" -o dist\windows\britobackup-bandeja.exe .\cmd\britobackup-bandeja
if ($LASTEXITCODE -ne 0) { throw "go build da bandeja falhou" }
go build -trimpath -ldflags "-s -w -H windowsgui" -o dist\windows\britobackup-identidade.exe .\cmd\britobackup-identidade
if ($LASTEXITCODE -ne 0) { throw "go build da identidade falhou" }
$iscc = @("${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$env:ProgramFiles\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) {
  choco install innosetup -y --no-progress | Out-Null
  $iscc = @("${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$env:ProgramFiles\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $iscc) { throw "Inno Setup 6 não encontrado" }
& $iscc /Qp "/DAppVersion=$Version" "/DAgentExe=$root\dist\windows\britobackup-agent.exe" "/DTrayExe=$root\dist\windows\britobackup-bandeja.exe" "/DIdentityExe=$root\dist\windows\britobackup-identidade.exe" packaging\windows\britobackup-agent.iss
if ($LASTEXITCODE -ne 0) { throw "ISCC falhou" }
Get-Item dist\britobackup-agent-setup.exe | Format-List Name, Length
