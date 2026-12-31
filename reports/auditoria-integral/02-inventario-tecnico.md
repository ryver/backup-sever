# DOCUMENTO 02 — INVENTÁRIO TÉCNICO

## Estrutura do projeto

| Item | Caminho | Função | Estado | Evidência |
|---|---|---|---|---|
| Backend Go | `/opt/britobackup-src/cmd/server`, `internal/*` | API, gRPC, orquestração | EXISTE E FUNCIONA | `go build ./...`, `go vet ./...` |
| Frontend React | `/opt/britobackup-src/web` | Interface web | EXISTE E FUNCIONA | build em `internal/webui/dist` |
| Banco MySQL | container `britobackup-db`, schema `britobackup` | Persistência | EXISTE E FUNCIONA | 38 migrações aplicadas |
| Agente Linux/Windows | `cmd/agent`, `internal/agentcore` | Execução de backup | EXISTE E FUNCIONA | agente host ativo |
| Comunicação | gRPC/TLS 1.3 | Server ↔ agente | EXISTE E FUNCIONA | `agentsrv/agentsrv.go`, `reverse.go` |
| Instalador Windows | `packaging/windows/britobackup-agent.iss` | Instalação | EXISTE (não testado nativo) | sem Inno Setup no host |
| Pacotes Linux | `packaging/agent/*` | .deb/.rpm | EXISTE | nfpm, systemd |
| Docker | `/opt/britobackup/docker-compose.server.yml` | Stack | EXISTE E FUNCIONA | containers healthy |
| Documentação | `docs/*` | Operação/migração | EXISTE | `docs/MIGRACAO-BRITOBACKUP.md` |

## Componentes principais

- `internal/auth`: senhas argon2id, TOTP, tokens aleatórios.
- `internal/enroll`: token de matrícula `cb1.`.
- `internal/agentsrv`: gRPC, matrícula, autenticação, canal.
- `internal/store`: persistência de agentes, tokens, jobs, runs, sessões, equipes, auditoria.
- `internal/httpapi`: API REST, sessões, CSRF, rate limit.
- `internal/secrets`: AES-256-GCM para segredos.
- `internal/tlsutil`: certificado autoassinado e pinning.

## Versões

- Imagens Docker locais: `ghcr.io/ryver/britobackup-server:0.0.99`, `ghcr.io/ryver/britobackup-agent:0.0.99`.
- Agente host: `/usr/local/bin/britobackup-agent` (0.0.99).
- Banco: MySQL 8.4.
- Go: 1.26.0 (módulo).
