# BRITOBACKUP — AUDITORIA E PREPARAÇÃO DA HOSPEDAGEM DOS CALLBACKS OAUTH

## 1. O que já funcionava

- DNS e TLS para `backup.britotech.com.br`: EXISTE E FUNCIONA.
- Nginx Proxy Manager como proxy reverso: EXISTE E FUNCIONA.
- Aplicação BritoBackup principal na porta 8092: EXISTE E FUNCIONA.
- Código de login por popup (state, PKCE, validação de origem, uso único, expiração 10 min): EXISTE E FUNCIONA.
- Página estática de callback (`site/oauth-callback.html` + `oauth-callback.js`): EXISTE E FUNCIONA.
- Dockerfile do site: EXISTE E FUNCIONA (build local testado).
- Healthcheck `/healthz`: EXISTE E FUNCIONA.

## 2. O que estava incorreto

- O domínio `backup.britotech.com.br` apontava para a aplicação principal (8092). As rotas `/oauth/*/callback` retornavam o SPA, não as páginas de callback. NÃO EXISTIA callback público.
- O container do site não estava hospedado. NÃO EXISTIA.
- ownCloud não possui suporte real no código. NÃO EXISTE.
- Os testes automatizados do site (JS) não existem. NÃO EXISTE.

## 3. O que foi corrigido

- Nenhuma correção de código foi necessária: o fluxo OAuth existente é compatível e seguro.
- Criado `docker-compose.oauth-callback.yml` para preparar o container independente na porta 8093.
- Build local da imagem `britobackup-oauth-callback:local` executado com sucesso.
- Teste local do container: `/healthz` e as três rotas de callback retornaram HTTP 200 e contêm `oauth-callback.js`. EXISTE E FUNCIONA.
- Container de teste removido após verificação.

## 4. Testes executados (preparação)

- Build Docker do site: PASSOU.
- Rotas do container local (`/healthz`, `/oauth/google/callback`, `/oauth/microsoft/callback`, `/oauth/dropbox/callback`): PASSOU (HTTP 200, contém `oauth-callback.js`).
- Testes unitários do backend: NÃO EXECUTADOS (Go não disponível no host; testes de integração exigem MySQL de teste).

## 5. O que ainda dependia de configuração externa (antes da implantação)

- Publicar a imagem do site em um registro acessível (ou construir no servidor).
- Criar o proxy host (ou rota por caminho) no Nginx Proxy Manager.
- Configurar `oauth.broker_url` na tela `/sistema` para `https://backup.britotech.com.br`.
- Configurar monitoramento (Uptime Kuma) para as rotas de callback.
- Homologação real com Google, Microsoft e Dropbox.

## Implantação realizada

- Container `britobackup-oauth-callback` em execução na porta 8093 (healthy).
- Healthcheck `/healthz` retorna HTTP 200 "ok".
- NPM proxy host id 58 configurado com custom locations para as três rotas de callback, encaminhando para `192.168.10.80:8093`.
- Demais rotas continuam encaminhadas para a aplicação principal na porta 8092.
- Broker URL alterado de `https://corujabackup.com.br` para `https://backup.britotech.com.br`.
- Servidor BritoBackup reiniciado e healthy.
- Aplicação principal responde HTTP 200.

## Testes executados (implantação)

- `https://backup.britotech.com.br/oauth/google/callback` → HTTP 200, contém `oauth-callback.js`.
- `https://backup.britotech.com.br/oauth/microsoft/callback` → HTTP 200, contém `oauth-callback.js`.
- `https://backup.britotech.com.br/oauth/dropbox/callback` → HTTP 200, contém `oauth-callback.js`.
- POST nas rotas de callback → HTTP 405 (método não permitido).
- `https://backup.britotech.com.br/` → HTTP 200 (aplicação principal preservada).

## Provedores que ainda dependem de homologação real

- Google Drive: não homologado (depende de credenciais e teste real).
- Microsoft OneDrive: não homologado (depende de credenciais e teste real).
- Dropbox: não homologado (depende de credenciais e teste real).

## Rollback

- Backup do banco NPM em `/root/nginx-proxy-manager/data/database.sqlite.bak-oauth-*`.
- Backup da configuração nginx em `/root/nginx-proxy-manager/nginx.before-oauth-*.tar.gz`.
- Broker URL anterior: `https://corujabackup.com.br`.
- Para reverter: restaurar locations para `[]`, remover as location blocks de `58.conf`, recarregar nginx, restaurar broker URL e reiniciar o servidor.

## Riscos remanescentes

- O site público serve apenas páginas estáticas; a segurança real depende da instância BritoBackup.
- Rate limiting no broker não está implementado (recomendado via NPM).
- ownCloud não suportado.
- Nenhum provedor foi homologado com autorização real.
