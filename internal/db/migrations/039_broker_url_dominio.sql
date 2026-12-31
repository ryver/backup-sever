-- BritoBackup · migração 039: corrige o endereço padrão do broker OAuth para o domínio oficial.
-- Atualiza somente valores que ainda estão nos endereços antigos do projeto. Configurações personalizadas são preservadas.
UPDATE settings
SET v = 'https://backup.britotech.com.br'
WHERE k = 'oauth.broker_url'
  AND (v = 'https://britobackup.com.br' OR v = 'https://corujabackup.com.br' OR v = 'https://www.britobackup.com.br');
