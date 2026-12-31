# DOCUMENTO 06 — PLANO DE EVOLUÇÃO

## P0 — Resolver antes de qualquer expansão

1. Corrigir inconsistência de versão (`VERSION`, README, web).
   - Evidência: `VERSION=0.0.18`, imagem `0.0.99`.
   - Arquivos: `VERSION`, `README.md`, `web/package.json`.

2. Atualizar configuração adiada no banco.
   - Evidência: `brand.theme=coruja`, `oauth.broker_url=https://corujabackup.com.br`, nomes/endereços antigos.
   - Tabelas: `settings`, `agents`, `jobs`, `enrollment_tokens`.

3. Migrar agentes Windows de teste ou gerar tokens novos.
   - Bloqueado por acesso administrativo.

## P1 — Resolver antes da operação empresarial

1. Implementar licenciamento por empresa (não existe hoje).
   - Tabelas novas: empresa, limite, ativação, histórico, suspensão.

2. Vincular agente a identificador de hardware.
   - Arquivos: `internal/agentcore/client.go`, `internal/agentsrv/agentsrv.go`.

3. Tornar rate limit persistente ou distribuído.
   - Arquivo: `internal/ratelimit/ratelimit.go`.

## P2 — Melhorias funcionais e arquiteturais

1. Padronizar prefixos de token para `BRTBK-*` com 256 bits.
   - Arquivos: `internal/enroll/token.go`, `internal/httpapi/handlers_security.go`.

2. Adicionar proteção contra replay (nonce/timestamp assinado).

3. Identificação persistente de dispositivos por serial/UUID.
   - Arquivo: `internal/agentcore/localdir.go`.

## P3 — Melhorias futuras

1. Atualizar logos/imagens (conteúdo ainda é arte antiga).
2. Limpar schema antigo `corujabackup` e imagens antigas (com autorização).
3. Remover volume de cache `coruja-gomod126` (com autorização).
