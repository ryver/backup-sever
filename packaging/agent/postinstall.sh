#!/bin/sh
# Depois de instalar ou atualizar o pacote (deb: "configure" [versão anterior]; rpm: 1 = instalação, 2 = atualização).
set -e
first=0
if [ "$1" = 1 ] || { [ "$1" = configure ] && [ -z "$2" ]; }; then
	first=1
fi
mkdir -p /etc/britobackup-agent /var/lib/britobackup-agent /var/backups/britobackup-agent
chmod 700 /etc/britobackup-agent /var/lib/britobackup-agent
chmod 750 /var/backups/britobackup-agent
chmod 600 /etc/britobackup-agent/britobackup-agent.conf
if [ -d /run/systemd/system ]; then
	systemctl daemon-reload >/dev/null 2>&1 || true
	systemctl enable britobackup-agent.service >/dev/null 2>&1 || true
	# instalação: sobe e espera o token; atualização: reinicia com a versão nova. Com backup ou restauração em andamento
	# (0.0.72), não reinicia: o agente passa sozinho para a versão nova quando terminar.
	busy=0
	if [ "$first" = 0 ] && systemctl is-active --quiet britobackup-agent.service 2>/dev/null; then
		rc=0
		BRITOBACKUP_CONFIG=/etc/britobackup-agent/britobackup-agent.conf /usr/bin/britobackup-agent ocupado >/dev/null 2>&1 || rc=$?
		[ "$rc" = 75 ] && busy=1
	fi
	if [ "$busy" = 1 ]; then
		echo "BritoBackup: há um backup ou uma restauração em andamento; o agente passa para a versão nova sozinho quando terminar."
	else
		systemctl restart britobackup-agent.service >/dev/null 2>&1 || true
	fi
fi
# firewall (0.0.91): abre a porta do agente para qualquer origem (o Server conecta nela), como o instalador do Windows.
# Só mexe no firewalld ou no ufw se estiverem ativos; a conexão é protegida pela matrícula e pela criptografia.
port=$(sed -n 's/^[[:space:]]*PORTA[[:space:]]*=[[:space:]]*\([0-9][0-9]*\).*/\1/p' /etc/britobackup-agent/britobackup-agent.conf 2>/dev/null | tail -n 1)
[ -n "$port" ] || port=23847
opened=""
if command -v firewall-cmd >/dev/null 2>&1 && firewall-cmd --state >/dev/null 2>&1; then
	if firewall-cmd --permanent --add-port="$port/tcp" >/dev/null 2>&1 && firewall-cmd --reload >/dev/null 2>&1; then
		opened="firewalld"
	fi
elif command -v ufw >/dev/null 2>&1 && LC_ALL=C ufw status 2>/dev/null | grep -q "Status: active"; then
	if ufw allow "$port/tcp" comment "BritoBackup - Agente" >/dev/null 2>&1; then
		opened="ufw"
	fi
fi
if [ "$first" = 1 ]; then
	if [ -n "$opened" ]; then
		fw="  2) Firewall: a porta $port/tcp já foi liberada no $opened. Se houver outro firewall no caminho, libere-a nele também."
	else
		fw="  2) Firewall: se a máquina tiver um, libere a porta $port/tcp (é por ela que o Server conecta no agente)."
	fi
	cat <<'MSG'

BritoBackup: agente instalado (serviço britobackup-agent).
  1) No painel, em Agentes › Novo agente, gere o token deste agente e coloque-o (e a porta, se não for
     a 23847) em /etc/britobackup-agent/britobackup-agent.conf:
       TOKEN=cb1....
       PORTA=23847
     e reinicie: sudo systemctl restart britobackup-agent
MSG
	echo "$fw"
	echo "  O Server conecta sozinho em seguida. Acompanhe: sudo journalctl -u britobackup-agent -f"
	echo
fi
exit 0
