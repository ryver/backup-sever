# DOCUMENTO 03 — MATRIZ DE SEGURANÇA

## Tokens encontrados

| Token | Prefixo | Comprimento | Entropia | Geração | Armazenamento | Validação | Expira | Revogável |
|---|---|---|---|---|---|---|---|---|
| Matrícula de agente | `cb1.` | ~80 chars | 256 bits | `internal/enroll/token.go` (`auth.RandomToken(32)`) | hash SHA-256 em `enrollment_tokens.token_hash` | hash em `agentsrv.Enroll` | sim (1–168h) | sim (delete pendente) |
| Credencial de agente | `<id>.` | ~48 chars | 256 bits | `agentsrv.Enroll` | hash SHA-256 em `agents.credential_hash` | `agentsrv.authenticate` (tempo constante) | não | sim (`revoked_at`) |
| Sessão web | cookie | ~43 chars | 256 bits | `httpapi/session.go` | hash SHA-256 em `sessions.id` | `currentUser` | sim (1–168h) | sim (delete sessão) |
| Dispositivo confiável 2FA | cookie | ~43 chars | 256 bits | `httpapi/trusted.go` | hash SHA-256 em `trusted_devices.id` | `TrustedDeviceOK` | sim (30 dias) | sim (delete todos) |
| Token de métricas | `cbm_` | ~47 chars | 256 bits | `handlers_security.go` | hash SHA-256 em `settings` | `metrics` | não | sim (delete setting) |
| Setup inicial | nenhum | variável | NÃO IDENTIFICADO | log do servidor | memória do processo | `setup` | uso único | não aplicável |
| JWT externo (OIDC) | JWT | variável | depende do provedor | provedor externo | não armazenado (claims) | `federation.Verify` | sim (exp do JWT) | depende do provedor |

## Observações de segurança

- Tokens armazenados como hash SHA-256, não em texto puro. EXISTE E FUNCIONA.
- Senhas de usuário com argon2id. EXISTE E FUNCIONA.
- Rate limit: matrícula 10 falhas/10 min por IP; autenticação 10 falhas/10 min por IP; login web 5 falhas/15 min por IP. EXISTE, mas em memória e zera ao reiniciar. RISCO IDENTIFICADO (médio).
- CSRF/Origin e cabeçalhos de segurança presentes. EXISTE E FUNCIONA.
- TLS 1.3 com certificado fixado pela impressão digital do token. EXISTE E FUNCIONA.
- Sem proteção explícita contra replay além do TLS. NÃO EXISTE.
- Agente não vinculado a hardware: copiar `agent.json` pode clonar a identidade. RISCO IDENTIFICADO (alto).
- Dois agentes podem ter o mesmo hostname; unicidade é pelo nome. EXISTE PARCIALMENTE.
- Sem licenciamento. NÃO EXISTE.
- Isolamento multiempresa real não existe; existe isolamento por equipe (`teams`) dentro de uma instância. EXISTE PARCIALMENTE.
- Segredos de nuvem cifrados com AES-256-GCM (chave em arquivo). EXISTE E FUNCIONA.
- Auditoria de ações administrativas em `audit_log`. EXISTE E FUNCIONA.
