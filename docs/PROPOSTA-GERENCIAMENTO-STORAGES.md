# Proposta: gerenciamento dinâmico de servidores de armazenamento

Data: 2026-12-30

Status: **análise e proposta apenas**. Nada foi implementado nesta etapa.

Objetivo: permitir que o administrador edite, pelo painel, um servidor SMB/Windows usado como destino de backup, sem alterar código, acessar o terminal ou mexer nos backups existentes.

## 1. O que já existe

| Requisito | Situação atual |
|---|---|
| 1. Editar IP, hostname, porta, compartilhamento, usuário, senha, domínio e pasta base | **Parcial.** O equipamento (nome, host, porta, tipo) só pode ser criado ou excluído; não há edição. O acesso (usuário, senha, domínio e, no SFTP, pasta) já tem `PUT /api/destinations/{id}/accesses/{aid}`. Compartilhamento e pasta base ficam no **job** (`dest_share`, `dest_base`), não no storage, e são editados junto com o job. Pasta local também não tem edição. |
| 2. Testar conexão, autenticação, leitura e escrita | **Quase completo.** `POST /api/destinations/test` conecta pelo agente, autentica e lista compartilhamentos SMB/exportações NFS. `POST /api/clouds/{id}/write-test` grava, relê, renomeia e apaga um arquivo temporário, conferindo escrita e leitura. Não existe um relatório único por etapa nem teste explícito de leitura de dados já existentes. |
| 3. Criptografar credenciais | **Existe.** `internal/secrets` usa AES-256-GCM (`secrets.Box`); a chave fica em `/data/secret.key` (permissão 0600), fora do banco. Configuração do equipamento e credenciais dos acessos são gravadas cifradas com prefixo `v1:`. Senhas não voltam pela API. |
| 4. Cadastrar mais de um servidor SMB | **Existe.** Cada servidor é um registro em `cloud_accounts` (tipo `smb`), com um ou mais acessos em `dest_accesses`. Vários storages SMB podem coexistir. |
| 5. Destino padrão e destinos diferentes por job | **Parcial.** Cada job escolhe seu storage (`cloud_account_id`), acesso, compartilhamento e pasta base. Cópias em outros storages existem para jobs `.tar` sem gravação direta. Etapas de job grupo herdam o storage do job principal. **Não existe destino padrão global ou por equipe**: todo job novo precisa escolher explicitamente. Na interface, "padrão" significa o storage do próprio job. |
| 6. Mostrar impacto antes de alterar storage usado por jobs | **Parcial.** Existe contagem de jobs por storage (`JobsUsingCloud`) e aviso ao excluir. Não há lista detalhada de jobs/cópias afetados, simulação de impacto nem confirmação para edição. |
| 7. Não alterar caminhos dos backups existentes | **Garantia atual.** Alterar o storage de um job limpa acesso/share/base, mantém `cloud_folder` e não move arquivos. Não há edição de equipamento. Essa garantia precisa ser mantida no novo fluxo. |
| 8. Não excluir ou mover arquivos na alteração de configuração | **Garantia atual.** Editar acesso ou job só altera metadados; retenção e exclusão só rodam na execução do backup. O teste de gravação cria e apaga apenas o arquivo temporário dele. |
| 9. Auditoria das alterações administrativas | **Parcial.** `store.Audit` grava em `audit_log` (usuário, ação, detalhe, IP); há `GET /api/audit` e CSV. Já existem ações como `destination.created`, `destination.access_created`, `destination.access_updated`, `destination.access_deleted`, `cloud.deleted`, `job.updated`, `cloud.team`. Faltam: edição de equipamento (não existe), detalhes antes/depois e registro de testes candidatos. |
| 10. Testar nova configuração antes de aplicar | **Parcial.** O teste aceita uma configuração nova no cadastro e aceita acesso editado sem salvar (`MergedAccess`). Não cobre edição de equipamento porque ela não existe. |

### Compatibilidade com agentes

O agente não fala com o banco nem com a API de storages. O Server monta a configuração atual do destino (`cloudmgr.JobDest`) e a envia no `JobSpec`/`CopySpec` (`pb.DestSpec` com `netdest.Config` em JSON) quando o agente sincroniza os jobs. Por isso, editar host, porta, compartilhamento, usuário, senha, domínio ou pasta base no Server não exige mudar o protocolo nem atualizar o agente.

Agentes Linux e Windows já usam o mesmo `internal/netdest` para SMB. A versão precisa apenas ser compatível com os recursos usados (por exemplo, listagem de compartilhamentos exige agente a partir da 0.0.39). Os jobs 116 e 119 já usam agente 0.0.99.

A correção de validação de pasta local em Windows (branch `fix/windows-local-storage-path`) é independente desta proposta e só afeta destinos de pasta local, não SMB.

## 2. Lacunas principais

1. Não há rota nem tela para editar o equipamento de um storage existente (host, porta, nome).
2. Compartilhamento e pasta base estão no job; uma edição "no servidor" precisa de regra clara para não mudar jobs sem confirmação.
3. Não há destino padrão da instalação (ou da equipe).
4. Não há relatório de impacto com jobs, cópias, agentes e consequências.
5. Não há teste da configuração candidata completa antes de aplicar.
6. A auditoria não registra valores anteriores e novos nem o resultado dos testes.

## 3. Proposta de solução

### 3.1 Modelo de dados

Manter `cloud_accounts` (equipamento + configuração cifrada) e `dest_accesses` (credenciais cifradas por acesso). Isso preserva os storages atuais e a compatibilidade com os agentes.

Adições mínimas:

- Um registro de configuração para o **destino padrão** (por exemplo, em `settings`, chave `storage.default_id`), com validação de que o storage existe e está visível para a equipe. Opcionalmente, no futuro, um padrão por equipe.
- Campos opcionais de **share/base padrão do storage** para novos jobs. Se não forem adicionados, a alternativa é manter share/base somente nos jobs e oferecer edição por job com impacto. Recomendação: adicionar o padrão no storage e usá-lo só em jobs novos ou sem valor.
- Nenhuma migração destrutiva. Jobs existentes continuam com seus valores atuais.

### 3.2 Editar o servidor pelo painel

Novo endpoint, por exemplo `PUT /api/destinations/{id}` (admin, ou operador com escopo na equipe do storage):

- Edita nome, host, porta e parâmetros do equipamento. O tipo (`smb`, `sftp`, etc.) não muda.
- Revalida e recifra a configuração com `secrets.Box`. Nunca devolve senha; senha vazia mantém a atual.
- Invalida caches do storage e chama `pushJobsOfAccount` para que os agentes dos jobs recebam a configuração nova na próxima sincronização.
- Registra auditoria `destination.updated` com o que mudou, sem segredos (por exemplo: "host: antigo -> novo; porta: 445 -> 446").
- Editar usuário, senha e domínio continua no endpoint de acesso já existente, agora com auditoria de mudança e aviso de impacto.
- Compartilhamento e pasta base:
  - O formulário do storage edita o padrão para novos jobs.
  - Para aplicar a jobs existentes, o administrador seleciona os jobs afetados depois de ver o impacto. Nada muda por padrão.
  - Alternativa mais simples, se o produto preferir: manter share/base apenas no job e expor na tela do storage a lista de jobs com edição individual e prévia de impacto.

### 3.3 Impacto antes de alterar

Novo endpoint `GET /api/destinations/{id}/impact` (ou `POST .../preview` com a configuração candidata) que devolve:

- Jobs e cópias que usam o storage, com agente, compartilhamento, pasta base e pasta no destino (`cloud_folder`).
- O que muda: host, porta, share, base, acesso.
- Consequências: o próximo backup grava no novo local; backups antigos não são movidos nem apagados; a retenção deixa de alcançar o local antigo; a próxima execução pode virar backup completo; jobs com pasta local no Windows podem ser bloqueados pela validação de caminho.
- Um identificador/hash do impacto. O `PUT` de aplicação exige esse identificador, para evitar que o usuário confirme com dados desatualizados.

A interface mostra um modal com essa lista e exige confirmação explícita. Nenhum arquivo é tocado na confirmação.

### 3.4 Testar a configuração candidata antes de aplicar

Estender o teste atual para aceitar a configuração **não salva** de um storage existente:

- Equipamento candidato + acesso candidato (senha vazia = a atual) + share/base candidatos.
- Executar pelo agente escolhido (o mesmo que acessa o storage) e devolver resultado por etapa:
  1. conexão;
  2. autenticação;
  3. listagem/leitura (compartilhamentos e pasta base);
  4. escrita e releitura de um arquivo temporário;
  5. remoção do arquivo temporário.
- O teste de escrita só pode criar e apagar o próprio arquivo temporário, nunca backup existente.
- No formulário de edição, liberar "Aplicar" somente depois de um teste aprovado ou exigir confirmação adicional consciente. Recomendação: seguir o padrão do cadastro e exigir teste aprovado para mudanças de conexão/credenciais.

### 3.5 Destino padrão e destinos por job

- Tela de administração (Storages ou Sistema) para escolher o storage padrão.
- O padrão só é sugerido/preenchido em jobs novos; o job continua gravando o `cloud_account_id` escolhido. Assim, mudar o padrão não altera nenhum job existente.
- Jobs podem continuar escolhendo outro storage, outro acesso, outro share/base e, quando aplicável, cópias.
- Se o storage padrão for excluído, a exclusão só é permitida depois de limpar a configuração de padrão.

### 3.6 Auditoria

- Reutilizar `audit_log` e `GET /api/audit` / CSV.
- Ações novas: `destination.updated`, `destination.default_set`, `destination.test_candidate`, `destination.share_default_updated` e aplicação em jobs.
- Gravar autor, data, IP, storage, campos alterados (antes/depois) e IDs dos jobs afetados, sempre sem senha, chave ou token.
- Registrar também tentativas negadas (escopo/permissão).

### 3.7 Segurança e permissões

- Apenas administrador ou operador com escopo na equipe do storage edita.
- Segredos nunca aparecem em respostas, logs ou auditoria.
- A chave continua em arquivo fora do banco; backup e rotação da chave ficam fora desta proposta.
- Testes de conexão e escrita correm com tempo limite e usam agente autorizado no escopo.

## 4. O que precisa ser desenvolvido

1. `internal/store`: configuração do destino padrão; campos opcionais de share/base padrão; consultas de impacto (jobs, cópias, agentes).
2. `internal/cloudmgr`: atualização do equipamento com recifragem; teste de candidato combinando equipamento/acesso candidatos com o atual; validação de share/base padrão.
3. `internal/httpapi`: `PUT /api/destinations/{id}`, `GET /api/destinations/{id}/impact`, extensão de `/api/destinations/test` para candidato, endpoints do destino padrão; auditoria; `pushJobsOfAccount` após edição.
4. Interface (`web`): editar servidor e acesso; seleção de share/base; modal de impacto; botão de testar candidato; configuração de destino padrão; avisos.
5. Testes: unitários e de integração com MySQL descartável; SMB real (container) para editar host/porta/share/base/credenciais e conferir que o backup seguinte usa o novo alvo; garantia de que jobs e arquivos antigos não são alterados; auditoria sem segredos; preservação de senha em branco; validação de escopo/permissão; regressão Linux e Windows.

## 5. Decisões pendentes

1. Destino padrão global ou por equipe?
2. Share/base padrão no storage (recomendado) ou edição apenas por job?
3. Exigir teste aprovado antes de aplicar qualquer mudança de conexão/credencial?
4. O que fazer quando o novo local não tiver os backups antigos: apenas avisar ou também oferecer cópia/migração manual em etapa separada?
5. Quem pode editar: só administrador ou também operador da equipe?

## 6. Riscos e cuidados

- Editar host/share/base de um storage usado muda o alvo dos próximos backups. Sem o modal de impacto e a confirmação, o administrador pode não perceber que a retenção deixará de limpar o local antigo.
- Alterar o destino padrão não deve reescrever jobs existentes.
- Testes de escrita precisam ficar restritos a um arquivo temporário próprio.
- A chave de criptografia precisa continuar no volume seguro; perder a chave impede abrir as credenciais.
- A compatibilidade com agentes antigos depende de manter os mesmos campos de `netdest.Config` e de validar versão mínima para recursos novos.
