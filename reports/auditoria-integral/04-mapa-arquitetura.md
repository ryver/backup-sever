# DOCUMENTO 04 — MAPA DE ARQUITETURA

## Diagrama

```
[Browser/UI] --HTTPS--> [Server Go (API + gRPC client)] --gRPC/TLS 1.3--> [Agent]
                                    | MySQL
                                    +-> /data (TLS cert, secret.key)
Agent --direto--> Storage (SMB/NFS/S3/nuvem)
```

## Fluxos

- O Server conecta nos agentes pelo endereço cadastrado.
- O agente se autentica com `Bearer <id>.<credencial>`.
- O Server envia jobs e recebe relatórios.
- O agente executa backups e envia resultados (fila local se offline).

## APIs

- REST em `/api/*` (autenticação por sessão/cookie).
- gRPC `britobackup.v1.AgentService` (Enroll, Connect, Download, FetchBackup).

## Banco de dados

- MySQL 8.4, 38 migrações.
- Tabelas: users, sessions, agents, enrollment_tokens, jobs, runs, restores, cloud_accounts, dest_accesses, notification_*, teams, user_teams, team_storages, audit_log, trusted_devices, mfa_email_codes, settings, schema_migrations.

## Comunicação

- Interna: gRPC/TLS 1.3.
- Externa: nuvens (OAuth), e-mail, Telegram, AD/LDAP, OIDC.

## Armazenamento

- Local do agente, SMB, NFS, S3 e compatíveis, Google Drive, OneDrive, Dropbox.
- Identificação por ponto de montagem, dispositivo (`Dev`) e tipo de sistema de arquivos.

## Dependências

- MySQL único.
- Servidor único.
- Certificado TLS único.
- Chave de criptografia em arquivo único (`secret.key`).

## Pontos únicos de falha

- Banco MySQL.
- Servidor.
- Certificado TLS.
- Chave de criptografia.
