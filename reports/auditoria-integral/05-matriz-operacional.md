# DOCUMENTO 05 — MATRIZ OPERACIONAL

## Backup

- Arquivos `.tar.gz` ou pasta; full/incremental; jobs com etapas; bancos; MikroTik. EXISTE E FUNCIONA.

## Restauração

- Navegação por catálogo, restauração seletiva, em outro agente/servidor. EXISTE E FUNCIONA.

## Armazenamento

- Identificação por ponto de montagem, dispositivo (`Dev`) e tipo de sistema de arquivos; sem número de série/UUID persistente. EXISTE PARCIALMENTE.

## Cenários de falha

- Backup interrompido: backup em pasta continua de onde parou. EXISTE E FUNCIONA.
- Servidor indisponível: agente agenda e executa sozinho; resultados na fila local. EXISTE E FUNCIONA.
- Reinstalação de agente: rematrícula automática com token novo. EXISTE E FUNCIONA.
- Clonagem de token: token de matrícula é de uso único e expira; credencial persistente pode ser clonada se o arquivo for copiado. RISCO IDENTIFICADO (alto).
- HD externo desconectado: risco de gravação no destino errado se remontado no mesmo caminho. RISCO IDENTIFICADO (médio).
- Disco cheio: aviso de storage quase cheio. EXISTE E FUNCIONA.
- Servidor reinicia durante gravação: execução pode ser perdida e marcada como tal. EXISTE E FUNCIONA.

## Compatibilidade

- Agentes antigos usam protocolo `coruja.v1` e não conectam ao servidor novo. RISCO IDENTIFICADO (alto).

## Integridade

- SHA-256, gzip, estrutura conferidos; teste de restauração real de bancos. EXISTE E FUNCIONA.

## Recuperação

- Servidor perdido: outro servidor lê backups no storage e restaura. EXISTE E FUNCIONA.
- Backup antigo: reconhecido nos dois formatos de nome. EXISTE E FUNCIONA.
