; Instalador do agente do BritoBackup para Windows (0.0.91), feito com o Inno Setup 6.
;
; Compilar (o workflow de release faz isso no windows-latest):
;   iscc /DAppVersion=0.0.99 /DAgentExe=..\..\dist\windows\britobackup-agent.exe packaging\windows\britobackup-agent.iss
;
; Instalação sem perguntas (para instalar em várias máquinas):
;   britobackup-agent-setup.exe /VERYSILENT /SUPPRESSMSGBOXES /TOKEN=cb1.... /PORTA=23847
;   /SEMFIREWALL não cria a regra do Firewall do Windows. Numa atualização, basta /VERYSILENT (token e porta ficam).
;
; O agente fica em "C:\Program Files\BritoBackup\Agente" e roda como o serviço "BritoBackup - Agente"
; (BritoBackupAgente, Sistema Local, início automático, reinício se cair). Configuração, dados, backups locais e log
; ficam em "C:\ProgramData\BritoBackup\Agente", só para o Sistema e os Administradores.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef AgentExe
  #define AgentExe "..\..\dist\windows\britobackup-agent.exe"
#endif
#ifndef TrayExe
  #define TrayExe "..\..\dist\windows\britobackup-bandeja.exe"
#endif
#ifndef IdentityExe
  #define IdentityExe "..\..\dist\windows\britobackup-identidade.exe"
#endif

[Setup]
AppId={{6B0C3E52-4C1F-4E8B-9C0D-C0A0B0C0FFEE}
AppName=BritoBackup - Agente
AppVersion={#AppVersion}
AppVerName=BritoBackup - Agente {#AppVersion}
AppPublisher=Henrique Fagundes
AppPublisherURL=https://britobackup.com.br
AppSupportURL=https://britobackup.com.br/guia
AppUpdatesURL=https://github.com/ryver/BritoBackup/releases
VersionInfoVersion={#AppVersion}.0
VersionInfoDescription=Instalador do agente do BritoBackup
VersionInfoProductName=BritoBackup
DefaultDirName={autopf}\BritoBackup\Agente
DisableProgramGroupPage=yes
UsePreviousAppDir=yes
LicenseFile=licenca.txt
DisableWelcomePage=no
OutputDir=..\..\dist
OutputBaseFilename=britobackup-agent-setup
SetupIconFile=britobackup.ico
UninstallDisplayIcon={app}\britobackup-agent.exe
UninstallDisplayName=BritoBackup - Agente
WizardStyle=modern
WizardSizePercent=110
WizardImageFile=wizard-164.bmp,wizard-328.bmp
WizardSmallImageFile=small-55.bmp,small-110.bmp
WizardImageStretch=yes
Compression=lzma2/max
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
PrivilegesRequired=admin
CloseApplications=no
SetupLogging=yes

[Languages]
Name: "ptbr"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Messages]
ptbr.WelcomeLabel1=Bem-vindo ao instalador do agente do BritoBackup
ptbr.WelcomeLabel2=O agente faz os backups desta máquina para o BritoBackup: pastas e arquivos (inclusive os que estiverem abertos, pela cópia de sombra do Windows) e roteadores MikroTik da rede.%n%nTenha à mão o token gerado no painel, em Agentes › Novo agente › Windows.%n%nVersão {#AppVersion}.
ptbr.FinishedHeadingLabel=Agente instalado
ptbr.FinishedLabelNoIcons=O agente já está rodando como o serviço "BritoBackup - Agente".%n%nVolte ao painel: ele conecta neste agente sozinho, pela porta informada.
ptbr.FinishedLabel=O agente já está rodando como o serviço "BritoBackup - Agente".%n%nVolte ao painel: ele conecta neste agente sozinho, pela porta informada.

[Files]
Source: "{#AgentExe}"; DestDir: "{app}"; DestName: "britobackup-agent.exe"; Flags: ignoreversion
Source: "{#TrayExe}"; DestDir: "{app}"; DestName: "britobackup-bandeja.exe"; Flags: ignoreversion
Source: "{#IdentityExe}"; DestDir: "{app}"; DestName: "britobackup-identidade.exe"; Flags: ignoreversion
Source: "licenca.txt"; DestDir: "{app}"; DestName: "LICENCA.txt"; Flags: ignoreversion

[Icons]
; atalho com o hostname real da máquina (constante {computername}, igual ao retorno de GetComputerName)
Name: "{commondesktop}\{computername}"; Filename: "{app}\britobackup-identidade.exe"; Comment: "BritoBackup - identificação desta máquina"
Name: "{commonprograms}\BritoBackup\{computername}"; Filename: "{app}\britobackup-identidade.exe"; Comment: "BritoBackup - identificação desta máquina"
Name: "{autoprograms}\BritoBackup\Pasta do agente (configuração e log)"; Filename: "{commonappdata}\BritoBackup\Agente"

[Registry]
; o ícone da bandeja (perto do relógio) abre no login de todos os usuários
Root: HKLM; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "BritoBackupBandeja"; ValueData: """{app}\britobackup-bandeja.exe"""; Flags: uninsdeletevalue

[Run]
Filename: "{app}\britobackup-agent.exe"; Parameters: "configurar ""{code:TokenValue}"" ""{code:PortValue}"""; StatusMsg: "Gravando a configuração..."; Flags: runhidden waituntilterminated
Filename: "{app}\britobackup-agent.exe"; Parameters: "servico instalar"; StatusMsg: "Registrando o serviço do agente..."; Flags: runhidden waituntilterminated
Filename: "{app}\britobackup-agent.exe"; Parameters: "firewall liberar {code:PortValue}"; StatusMsg: "Liberando a porta no Firewall do Windows..."; Flags: runhidden waituntilterminated; Check: WantFirewall
Filename: "{app}\britobackup-agent.exe"; Parameters: "servico iniciar"; StatusMsg: "Iniciando o agente..."; Flags: runhidden waituntilterminated
Filename: "{app}\britobackup-bandeja.exe"; Flags: nowait runasoriginaluser skipifsilent
Filename: "https://britobackup.com.br/guia#agentes"; Description: "Abrir o guia de uso"; Flags: postinstall shellexec skipifsilent unchecked nowait

[UninstallRun]
Filename: "{sys}\taskkill.exe"; Parameters: "/F /IM britobackup-bandeja.exe"; Flags: runhidden waituntilterminated; RunOnceId: "FecharBandeja"
Filename: "{sys}\taskkill.exe"; Parameters: "/F /IM britobackup-identidade.exe"; Flags: runhidden waituntilterminated; RunOnceId: "FecharIdentidade"
Filename: "{app}\britobackup-agent.exe"; Parameters: "servico remover"; Flags: runhidden waituntilterminated; RunOnceId: "RemoverServico"
Filename: "{app}\britobackup-agent.exe"; Parameters: "firewall remover"; Flags: runhidden waituntilterminated; RunOnceId: "RemoverFirewall"

[Code]
var
  TokenPage: TInputQueryWizardPage;
  FirewallPage: TInputOptionWizardPage;
  Upgrading: Boolean;

function ConfigFile(): String;
begin
  Result := ExpandConstant('{commonappdata}\BritoBackup\Agente\britobackup-agent.conf');
end;

function ConfigValue(Key: String): String;
var
  Lines: TArrayOfString;
  I, P: Integer;
  L: String;
begin
  Result := '';
  if not LoadStringsFromFile(ConfigFile(), Lines) then exit;
  for I := 0 to GetArrayLength(Lines) - 1 do
  begin
    L := Trim(Lines[I]);
    P := Pos('=', L);
    if (P > 1) and (CompareText(Trim(Copy(L, 1, P - 1)), Key) = 0) then
      Result := Trim(Copy(L, P + 1, Length(L)));
  end;
end;

function ValidPort(S: String): Boolean;
var
  N: Integer;
begin
  N := StrToIntDef(Trim(S), 0);
  Result := (N >= 1) and (N <= 65535);
end;

// o mesmo formato do painel: cb1.<impressão digital>.<segredo>
function LooksLikeToken(S: String): Boolean;
begin
  S := Trim(S);
  Result := (Copy(S, 1, 4) = 'cb1.') and (Length(S) >= 60) and (Pos(' ', S) = 0);
end;

function HasSwitch(Name: String): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
    if CompareText(ParamStr(I), Name) = 0 then
      Result := True;
end;

procedure InitializeWizard();
var
  Port: String;
begin
  Upgrading := FileExists(ConfigFile()) and (ConfigValue('PORTA') <> '');

  TokenPage := CreateInputQueryPage(wpLicense, 'Conexão com o painel',
    'Cole o token e confira a porta do agente.',
    'No painel do BritoBackup, em Agentes › Novo agente › Windows, copie o token de matrícula (uso único) e cole abaixo. ' +
    'A porta é a mesma que você cadastrou lá: é por ela que o Server conecta neste agente.');
  TokenPage.Add('Token de matrícula:', False);
  TokenPage.Add('Porta do agente:', False);
  Port := ExpandConstant('{param:PORTA|}');
  if Port = '' then Port := ConfigValue('PORTA');
  if Port = '' then Port := '23847';
  TokenPage.Values[0] := ExpandConstant('{param:TOKEN|}');
  TokenPage.Values[1] := Port;
  if Upgrading then
    TokenPage.SubCaptionLabel.Caption := TokenPage.SubCaptionLabel.Caption + #13#10#13#10 +
      'Este agente já está instalado: deixe o token em branco para manter a matrícula atual.';

  FirewallPage := CreateInputOptionPage(TokenPage.ID, 'Firewall do Windows',
    'Libere a porta do agente para o Server.',
    'O Server do BritoBackup precisa conectar nesta máquina pela porta do agente. A regra libera a porta para ' +
    'qualquer origem (a conexão é protegida pela matrícula e pela criptografia). Se você usa outro firewall, ' +
    'libere a porta nele também.', False, False);
  FirewallPage.Add('Criar a regra "BritoBackup - Agente" no Firewall do Windows');
  FirewallPage.Values[0] := not HasSwitch('/SEMFIREWALL');
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = TokenPage.ID then
  begin
    TokenPage.Values[0] := Trim(TokenPage.Values[0]);
    if (TokenPage.Values[0] = '') and not Upgrading then
    begin
      MsgBox('Cole o token de matrícula gerado no painel (Agentes › Novo agente › Windows).', mbError, MB_OK);
      Result := False;
    end
    else if (TokenPage.Values[0] <> '') and not LooksLikeToken(TokenPage.Values[0]) then
    begin
      MsgBox('Esse token não tem o formato do gerado no painel (começa com "cb1."). Copie de novo, sem espaços.', mbError, MB_OK);
      Result := False;
    end
    else if not ValidPort(TokenPage.Values[1]) then
    begin
      MsgBox('Porta inválida: use um número de 1 a 65535 (o padrão é 23847).', mbError, MB_OK);
      Result := False;
    end;
  end;
end;

function TokenValue(Param: String): String;
begin
  Result := Trim(TokenPage.Values[0]);
end;

function PortValue(Param: String): String;
begin
  Result := Trim(TokenPage.Values[1]);
end;

function WantFirewall(): Boolean;
begin
  Result := FirewallPage.Values[0];
end;

function InitializeSetup(): Boolean;
begin
  Result := True;
  // instalação silenciosa nova sem token: não tem como matricular
  if WizardSilent() and (ExpandConstant('{param:TOKEN|}') = '') and not FileExists(ConfigFile()) then
  begin
    Log('Instalação silenciosa sem /TOKEN= numa máquina sem agente.');
    SuppressibleMsgBox('Informe o token: britobackup-agent-setup.exe /VERYSILENT /TOKEN=cb1....', mbError, MB_OK, IDOK);
    Result := False;
  end;
end;

// Atualização: não troca o agente no meio de um backup ou de uma restauração (espera até 2 horas) e para o serviço.
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Exe: String;
  Code, Waited: Integer;
begin
  Result := '';
  // o ícone da bandeja, aberto na sessão de cada usuário, trava o executável dele
  Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /IM britobackup-bandeja.exe', '', SW_HIDE, ewWaitUntilTerminated, Code);
  Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /IM britobackup-identidade.exe', '', SW_HIDE, ewWaitUntilTerminated, Code);
  Exe := ExpandConstant('{app}\britobackup-agent.exe');
  if not FileExists(Exe) then exit;
  Waited := 0;
  while Exec(Exe, 'ocupado', '', SW_HIDE, ewWaitUntilTerminated, Code) and (Code = 75) and (Waited < 7200) do
  begin
    WizardForm.PreparingLabel.Caption := 'O agente está no meio de um backup ou de uma restauração. A atualização continua sozinha assim que ele terminar...';
    WizardForm.PreparingLabel.Visible := True;
    Sleep(15000);
    Waited := Waited + 15;
  end;
  Exec(Exe, 'servico parar', '', SW_HIDE, ewWaitUntilTerminated, Code);
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo, MemoTypeInfo, MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
var
  T: String;
begin
  if TokenValue('') <> '' then T := 'novo (será usado na primeira conexão do Server)' else T := 'mantido (já matriculado)';
  Result := MemoDirInfo + NewLine + NewLine +
    'Conexão com o painel:' + NewLine + Space + 'Token: ' + T + NewLine + Space + 'Porta do agente: ' + PortValue('') + NewLine + NewLine +
    'Firewall do Windows:' + NewLine + Space;
  if not WantFirewall() then
    Result := Result + 'sem regra (libere a porta no seu firewall)'
  else
    Result := Result + 'porta ' + PortValue('') + ' liberada para qualquer origem';
  Result := Result + NewLine + NewLine + 'Serviço:' + NewLine + Space + 'BritoBackup - Agente (início automático)' + NewLine + NewLine +
    'Configuração, backups locais e log:' + NewLine + Space + ExpandConstant('{commonappdata}\BritoBackup\Agente');
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Dir: String;
begin
  if CurUninstallStep = usPostUninstall then
  begin
    Dir := ExpandConstant('{commonappdata}\BritoBackup\Agente');
    if DirExists(Dir) and not UninstallSilent() then
      if MsgBox('Apagar também a configuração, a matrícula, o log e os backups locais deste agente?' + #13#10#13#10 +
                Dir + #13#10#13#10 +
                'Escolha Não para manter (por exemplo, para reinstalar sem matricular de novo).',
                mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES then
        DelTree(Dir, True, True, True);
  end;
end;
