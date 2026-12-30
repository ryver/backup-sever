# Teste do instalador (CI, windows-latest): instala sem perguntas, confere o serviço, a porta, a configuração e as
# permissões; atualiza por cima sem token; desinstala e confere que o serviço e a regra do firewall sumiram.
$ErrorActionPreference = "Stop"
$setup = Resolve-Path "$PSScriptRoot\..\..\dist\britobackup-agent-setup.exe"
$token = "cb1." + ("a" * 32) + "." + ("b" * 43)
$conf = "$env:ProgramData\BritoBackup\Agente\britobackup-agent.conf"
$exe = "$env:ProgramFiles\BritoBackup\Agente\britobackup-agent.exe"
function Fail($m) { Write-Host "FALHOU: $m"; if (Test-Path "$env:ProgramData\BritoBackup\Agente\logs\britobackup-agent.log") { Get-Content "$env:ProgramData\BritoBackup\Agente\logs\britobackup-agent.log" -Tail 40 }; exit 1 }
function WaitPort($p) { for ($i = 0; $i -lt 30; $i++) { if (Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue) { return $true }; Start-Sleep 1 }; return $false }

# 1) silenciosa sem token numa máquina sem agente: recusa
$p = Start-Process $setup -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART" -Wait -PassThru
if ($p.ExitCode -eq 0) { Fail "instalou sem token" }

# 2) instalação nova
$p = Start-Process $setup -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/TOKEN=$token", "/PORTA=24555", "/LOG=$env:TEMP\setup1.log" -Wait -PassThru
if ($p.ExitCode -ne 0) { Get-Content "$env:TEMP\setup1.log" -Tail 40; Fail "instalação: código $($p.ExitCode)" }
$s = Get-Service BritoBackupAgente
if ($s.Status -ne "Running") { Fail "serviço não está rodando: $($s.Status)" }
if ($s.StartType -ne "Automatic") { Fail "início do serviço: $($s.StartType)" }
if (-not (WaitPort 24555)) { Fail "o agente não abriu a porta 24555" }
$c = Get-Content $conf -Raw
if ($c -notmatch "(?m)^TOKEN=$([regex]::Escape($token))\r?$") { Fail "token não gravado" }
if ($c -notmatch "(?m)^PORTA=24555\r?$") { Fail "porta não gravada" }
$rule = Get-NetFirewallRule -DisplayName "BritoBackup - Agente" -ErrorAction SilentlyContinue
if (-not $rule) { Fail "regra do firewall não criada" }
$addr = ($rule | Get-NetFirewallAddressFilter).RemoteAddress
if ("$addr" -ne "Any") { Fail "a regra do firewall deveria valer para qualquer origem: $addr" }
$acl = (Get-Acl "$env:ProgramData\BritoBackup\Agente").Access | ForEach-Object { $_.IdentityReference.Value }
if ($acl | Where-Object { $_ -match "Users|Usu" }) { Fail "a pasta do agente está aberta para usuários comuns: $acl" }
if (-not (Test-Path "$env:ProgramFiles\BritoBackup\Agente\britobackup-bandeja.exe")) { Fail "ícone da bandeja não instalado" }
$identity = "$env:ProgramFiles\BritoBackup\Agente\britobackup-identidade.exe"
if (-not (Test-Path $identity)) { Fail "executável de identificação não instalado" }
$shortcut = Join-Path ([Environment]::GetFolderPath('CommonDesktopDirectory')) "$env:COMPUTERNAME.lnk"
if (-not (Test-Path $shortcut)) { Fail "atalho com o hostname não criado na área de trabalho: $shortcut" }
$ws = New-Object -ComObject WScript.Shell
$lnk = $ws.CreateShortcut($shortcut)
if ($lnk.TargetPath -ne $identity) { Fail "atalho do hostname aponta para '$($lnk.TargetPath)'" }
# a janela de identificação deve abrir e continuar aberta até ser fechada
$id = Start-Process $identity -PassThru
Start-Sleep 2
if ($id.HasExited) { Fail "britobackup-identidade.exe fechou sozinho (código $($id.ExitCode))" }
Stop-Process -Id $id.Id -Force
# ícone e descrição embutidos pelo go-winres no mesmo recurso (Programas e Recursos mostra o ícone do britobackup-agent.exe)
foreach ($f in "britobackup-agent.exe", "britobackup-bandeja.exe", "britobackup-identidade.exe") {
  $vi = (Get-Item "$env:ProgramFiles\BritoBackup\Agente\$f").VersionInfo
  if ($vi.ProductName -ne "BritoBackup" -or -not $vi.FileDescription) { Fail "$f sem descrição: '$($vi.ProductName)' '$($vi.FileDescription)'" }
}
if (-not (Get-ItemProperty "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run" -Name BritoBackupBandeja -ErrorAction SilentlyContinue)) { Fail "ícone da bandeja fora do login" }
Start-Sleep 4
$st = Get-Content "$env:ProgramData\BritoBackup\Estado\agente.json" -Raw | ConvertFrom-Json
if ($st.porta -ne "24555" -or ((Get-Date) - [datetime]$st.atualizado).TotalSeconds -gt 20) { Fail "estado para a bandeja não publicado: $($st | ConvertTo-Json -Compress)" }
& $exe ocupado; if ($LASTEXITCODE -ne 0) { Fail "ocupado devolveu $LASTEXITCODE" }
& $exe -version

# 3) atualização por cima, sem token: mantém token e porta
$p = Start-Process $setup -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/LOG=$env:TEMP\setup2.log" -Wait -PassThru
if ($p.ExitCode -ne 0) { Get-Content "$env:TEMP\setup2.log" -Tail 40; Fail "atualização: código $($p.ExitCode)" }
$c = Get-Content $conf -Raw
if ($c -notmatch "(?m)^TOKEN=$([regex]::Escape($token))\r?$" -or $c -notmatch "(?m)^PORTA=24555\r?$") { Fail "a atualização perdeu token/porta" }
if ((Get-Service BritoBackupAgente).Status -ne "Running") { Fail "serviço parado depois da atualização" }
if (-not (WaitPort 24555)) { Fail "porta fechada depois da atualização" }

# 4) se o agente cair, o Windows o sobe de novo
Stop-Process -Name britobackup-agent -Force
Start-Sleep 12
if ((Get-Service BritoBackupAgente).Status -ne "Running") { Fail "o serviço não voltou depois de cair" }

# 5) desinstalação
$un = Get-ChildItem "$env:ProgramFiles\BritoBackup\Agente\unins*.exe" | Select-Object -First 1
$p = Start-Process $un.FullName -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART" -Wait -PassThru
Start-Sleep 3
if (Get-Service BritoBackupAgente -ErrorAction SilentlyContinue) { Fail "o serviço ficou depois de desinstalar" }
if (Get-NetFirewallRule -DisplayName "BritoBackup - Agente" -ErrorAction SilentlyContinue) { Fail "a regra do firewall ficou" }
if (Test-Path $exe) { Fail "o executável ficou" }
if (Test-Path $identity) { Fail "o executável de identificação ficou" }
if (Test-Path $shortcut) { Fail "o atalho com o hostname ficou depois de desinstalar" }
if (Get-ItemProperty "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run" -Name BritoBackupBandeja -ErrorAction SilentlyContinue) { Fail "o ícone da bandeja ficou no login" }
if (-not (Test-Path $conf)) { Fail "a desinstalação silenciosa não deve apagar a configuração" }
Write-Host "instalador OK"
