# Migração Coruja Backup → BritoBackup

Data: 2026-12-30
Ambiente: desenvolvimento e homologação controlados pelo proprietário.
Branch do código: `migracao/britobackup` em `/opt/britobackup-src` (commit local, sem push).
Remotos: `origin = https://github.com/ryver/BritoBackup.git`; `upstream = https://github.com/AprendendoLinux/corujabackup.git`.

## 1. Inventário inicial

- Código: `/opt/britobackup-src` (Go 1.26, React/Vite, proto gRPC, empacotamento `.deb/.rpm`, instalador Windows Inno Setup).
- 338 arquivos com "coruja" (226 `.go`, 34 `.sql`, 20 `.tsx`, 13 `.md`, 8 `.yml`, scripts, HTML, CSS, proto, Dockerfile).
- Containers: `corujabackup-db`, `corujabackup-permissoes`, `corujabackup-server`, `corujabackup-agent`; imagens `ghcr.io/aprendendolinux/corujabackup-*`.
- Serviços no host: `coruja-agent.service` (ativo) e `coruja-agent-staging.service` (inativo), binário `/usr/local/bin/coruja-agent`.
- Agentes cadastrados no banco:
  - id 2 `coruja-host` (srv-saga, Linux, host, 192.168.10.80:23847)
  - id 3 `note` (Ryver, Windows, 192.168.10.37:23847 — inacessível na rede)
  - id 5 `coruja-server` (contêiner, 172.18.0.3)
  - id 7 `NOTE_ANTIGO` (Windows, 192.168.10.123:23847)
- Dados: 103 jobs, 593 execuções, 4 agentes, banco `corujabackup`, diretórios `/srv/coruja-server`, `/srv/coruja-backups`, `/var/lib/coruja-agent`.

## 2. Backup prévio (rollback)

Diretório: `/root/backups/britobackup-migration-20261230-195927` (caminho também em `/root/.britobackup-migration-backup-dir`).

Conteúdo: dump SQL `corujabackup-db.sql`, código-fonte `corujabackup-src.tar.gz`, estado do host `host-coruja-state.tar.gz`, cópia de `/var/lib/coruja-agent`, `docker-compose.server.yml` antigo, `containers-inspect.json`, `settings.txt` e `git-head.txt`.

## 3. Mapeamento aplicado

| Antigo | Novo |
| :--- | :--- |
| Marca `Coruja Backup` | `BritoBackup` |
| Módulo/repo `github.com/AprendendoLinux/corujabackup` | `github.com/ryver/BritoBackup` |
| Imagens `ghcr.io/aprendendolinux/corujabackup-*` | `ghcr.io/ryver/britobackup-*` |
| Binários `coruja-agent`, `coruja-server`, `coruja-bandeja` | `britobackup-agent`, `britobackup-server`, `britobackup-bandeja` |
| Instalador `coruja-agent-setup.exe` | `britobackup-agent-setup.exe` |
| Serviço Windows `CorujaBackupAgente` / `Coruja Backup - Agente` | `BritoBackupAgente` / `BritoBackup - Agente` |
| Variáveis `CORUJA_*` | `BRITOBACKUP_*` |
| Proto `coruja.v1` / `proto/coruja/v1` | `britobackup.v1` / `proto/britobackup/v1` (regenerado) |
| Config Linux `/etc/coruja-agent/coruja-agent.conf` | `/etc/britobackup-agent/britobackup-agent.conf` |
| Dados Linux `/var/lib/coruja-agent` | `/var/lib/britobackup-agent` |
| Pastas `/srv/coruja-server`, `/srv/coruja-backups` | `/srv/britobackup-server`, `/srv/britobackup-backups` |
| Contêineres `corujabackup-*` | `britobackup-*` |
| Banco/usuário `corujabackup` | banco/usuário `britobackup` |
| Site `corujabackup.com.br` | `britobackup.com.br` (ajustar DNS/secrets depois) |

Nomes com `britobackup-agente`/`britobackups` em exemplos de caminhos de docs/testes vieram da substituição direta e são apenas exemplos de diretório.

## 4. Alterações executadas

### Código
- Renomeação dos 338 arquivos de texto, pastas e assets (`cmd/britobackup-bandeja`, `proto/britobackup`, `internal/report/assets/logo-britobackup.png`, `web/public/logo-britobackup.png`, `site/britobackup-*.png`, vídeo, banner, ícone `.ico`, `.service`, `.conf`, `.iss`).
- `internal/pb` regenerado por `scripts/gen-proto.sh` com `britobackup.v1`.
- `gofmt` aplicado; `go build ./...`, `go vet ./...` e build Windows (`agent`, `bandeja`, `identidade`) passaram.
- Frontend (`npm install && npm run build`) gerado com marca nova; `internal/webui/dist` é artefato ignorado pelo Git.
- Ajustes manuais de textos que usavam "coruja" como o pássaro/ícone (ex.: "o ícone na bandeja") e remoção do emoji de coruja do README.

### Identificação da máquina (Windows)
- Novo `cmd/britobackup-identidade` → gera `britobackup-identidade.exe` (janela Win32 nativa com o hostname real e botão "Copiar hostname"; build `windowsgui`, ícone/versão via `go-winres` no `build.ps1`).
- Instalador `packaging/windows/britobackup-agent-setup.exe`:
  - instala `britobackup-identidade.exe` em `{app}`;
  - cria atalhos com o hostname real (`{computername}`) na área de trabalho pública (`{commondesktop}\{computername}`) e no menu Iniciar (`{commonprograms}\BritoBackup\{computername}`), apontando para o executável;
  - encerra o executável de identificação em atualização/desinstalação;
  - desinstalação remove executável e atalhos.
- `smoke.ps1` atualizado para verificar o executável, o atalho com hostname, a execução da janela, a atualização e a remoção.
- `docs/INSTALACAO.md` atualizado com o atalho de identificação.

### Infraestrutura
- Imagens locais construídas (sem push): `ghcr.io/ryver/britobackup-server:0.0.99` e `ghcr.io/ryver/britobackup-agent:0.0.99` (também `:latest`).
- Novo compose em `/opt/britobackup/docker-compose.server.yml` (porta 8092, volumes e variáveis novos).
- Contêineres antigos removidos; novos: `britobackup-db`, `britobackup-permissoes`, `britobackup-server`, `britobackup-agent` (todos exceto `permissoes`, que encerra após rodar, ativos e saudáveis).
- Diretórios movidos preservando dados: `/srv/coruja-server → /srv/britobackup-server`, `/srv/coruja-backups → /srv/britobackup-backups`, `/var/lib/coruja-agent → /var/lib/britobackup-agent`.
- Agente do host: binário `/usr/local/bin/britobackup-agent`, dados em `/var/lib/britobackup-agent`, serviço `britobackup-agent.service` habilitado e ativo. Serviços `coruja-agent.service` e `coruja-agent-staging.service` e binários antigos removidos (backup preservado).
- `docker-compose.server.yml` antigo mantido apenas no backup; `/opt/coruja-backup` renomeado para `/opt/britobackup`.

### Banco de dados
- Dump preservado. Criado banco `britobackup` e usuário `britobackup` em MySQL 8.4; importados 103 jobs, 593 execuções e 4 agentes.
- Schema antigo `corujabackup` e usuário antigo mantidos no mesmo MySQL para rollback (não removidos sem autorização).
- Jobs 63 e 114 (backup do banco do próprio Server) atualizados para contêiner `britobackup-db`, usuário `britobackup`, banco `britobackup` (configuração criptografada regravada).
- **Adiado por instrução do usuário:** renomear no banco os agentes 2/5, os jobs 7/8/9/67/68/69 (nomes/caminhos/subpastas), o tema `brand.theme` e `oauth.broker_url`. O servidor usa o agente local pelo nome do compose e os dois agentes Linux conectam normalmente; os jobs antigos de pastas ainda apontam para caminhos antigos e devem ser ajustados antes de reativar.

## 5. Validação executada

- `go build ./...`: PASS.
- `go vet ./...` e `gofmt -l .` (sem saída): PASS.
- Build cruzado Windows amd64 de `britobackup-agent.exe`, `britobackup-bandeja.exe` e `britobackup-identidade.exe`: PASS.
- Frontend `npm run build`: PASS.
- Interface web em `http://127.0.0.1:8092/`: responde com `<title>BritoBackup</title>` e assets novos.
- Servidor: saudável; log `iniciando versão=0.0.99 banco=britobackup:***@tcp(db:3306)/britobackup`, `banco pronto migrações_aplicadas=[]`.
- Agentes Linux conectados: id 5 (`britobackup-agent` no Docker) e id 2 (`srv-saga`, host) em `agente conectado` no log do Server.
- Testes Go (`go test -p 1 -count=1 ./...` com MySQL 8.4 descartável): todos os pacotes passaram, inclusive `internal/e2e`, `internal/agentsrv`, `internal/agentcore`, `internal/netdest`, `internal/db`, `internal/store`. O pacote `internal/httpapi` inteiro estourou o tempo limite no ambiente (testes da família `TestEquipes*`); os mesmos testes isolados passam no código novo (~11 s), e o pacote inteiro também estoura na branch antiga `ba4d5ea` neste mesmo MySQL descartável, indicando flutuação/lentidão preexistente do pacote inteiro, não regressão da renomeação.

## 6. Pendências e bloqueios

1. **Agentes Windows de teste (`note` 192.168.10.37 e `NOTE_ANTIGO` 192.168.10.123): não migrados.** O ambiente não tem acesso administrativo a essas máquinas (porta 445 responde em .123, mas o login SMB não foi aceito; .37 está inacessível; nenhum WinRM/SSH disponível). Os agentes antigos usam o protocolo `coruja.v1`, então não vão conectar ao Server novo até reinstalar o instalador novo. A máquina 192.168.10.216 também não responde.
2. **Instalador Windows**: os executáveis foram compilados por cruzamento, mas o `.exe` do instalador e os testes nativos (`smoke.ps1`) exigem Windows com Inno Setup 6. O CI Windows só roda no GitHub e não houve push (sem credencial).
3. **Testes nativos Windows e homologação real do `britobackup-identidade.exe`**: não executados (sem Windows/Wine no ambiente). A janela e o atalho com hostname só foram revisados no código e no smoke script.
4. **Configuração adiada no banco**: itens descritos na seção 4 (agentes, jobs de pastas, tema/URL). Jobs antigos podem falhar até o ajuste.
5. **Execução real de backup/restauração na stack nova**: o fluxo ponta a ponta foi validado pela suíte `internal/e2e`; ainda não foi disparado um job real pela interface/agenda.
6. **Imagens/identidade visual**: os arquivos de logo/banner/vídeo foram renomeados, mas o conteúdo ainda é a arte antiga; trocar pelos arquivos do Grupo Ryver Brito depois.
7. **Publicação**: sem push, sem tag, sem publicação de imagens no GHCR. O remote `origin` já aponta para o repositório novo.
8. **Limpeza posterior (com autorização)**: schema/usuário antigos no MySQL, imagens antigas no Docker, volume de cache `coruja-gomod126`, pastas antigas de backup no SMB (`Coruja Backup`, `coruja-staging`, arquivos `*.coruja-part`) e o próprio diretório `/opt/britobackup-src` (renomear depois).

## 7. Rollback

Com o backup em mãos:

```sh
# parar a stack nova
docker compose -f /opt/britobackup/docker-compose.server.yml down
# restaurar compose e diretórios antigos (o backup contém o estado do host)
tar -xzf $BK/host-coruja-state.tar.gz -C /
cp $BK/docker-compose.server.yml /opt/coruja-backup/docker-compose.server.yml
mv /srv/britobackup-server /srv/coruja-server
mv /srv/britobackup-backups /srv/coruja-backups
# banco antigo continua no MySQL (schema corujabackup); subir a stack antiga novamente
```

Código: `git checkout fix/windows-local-storage-path` (commit anterior à migração) na cópia antiga preservada em `$BK/corujabackup-src.tar.gz`.
