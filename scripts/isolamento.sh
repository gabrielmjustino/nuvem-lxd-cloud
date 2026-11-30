#!/usr/bin/env bash
# Fase 4: exposicao e isolamento DEV x PROD. Evidencias em docs/evidencias/
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [ -f .env ]; then set -a; . ./.env; set +a; fi
lxc project switch "final-equipe${EQUIPE:?}"
EV=docs/evidencias
PORTA_DB=3306; if [ "$(echo "${TRILHA:-A}" | tr a-z A-Z)" = "B" ]; then PORTA_DB=5432; fi
TESTE="echo > /dev/tcp/10.10.10.12/$PORTA_DB"
VM_IP="${VM_IP:-$(ip -4 route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}' | head -1)}"

{ echo "== 4.1 dispositivos"; lxc config device list proxy; echo "-- db (nenhum proxy esperado):"; lxc config device list db
  echo "== portas no host"; sudo ss -tlnp | grep -E ':(8081|8444|8443|3306|5432)'; } 2>&1 | tee $EV/04-1-exposicao.txt
echo ">> No notebook (PowerShell): Test-NetConnection $VM_IP -Port 8444 (True) e -Port $PORTA_DB (False). Salve os prints."

lxc delete -f teste-dev 2>/dev/null || true
lxc init ubuntu:24.04 teste-dev -p perfil-base
lxc config device override teste-dev eth0 network=net-dev
lxc start teste-dev
lxc exec teste-dev -- cloud-init status --wait >/dev/null || true
{ echo "== 4.2 ANTES das ACLs"; lxc exec teste-dev -- bash -c "timeout 3 bash -c '$TESTE' && echo ALCANCOU || echo BLOQUEADO"; } | tee $EV/04-2-antes.txt

acl_cria() { lxc network acl show "$1" >/dev/null 2>&1 || lxc network acl create "$1"; }
acl_cria acl-prod
lxc network acl rule add acl-prod ingress action=drop source=10.10.20.0/24 2>/dev/null || true
lxc network acl rule add acl-prod egress  action=drop destination=10.10.20.0/24 2>/dev/null || true
acl_cria acl-dev
lxc network acl rule add acl-dev ingress action=drop source=10.10.10.0/24 2>/dev/null || true
lxc network acl rule add acl-dev egress  action=drop destination=10.10.10.0/24 2>/dev/null || true
for n in prod dev; do
  lxc network set net-$n security.acls=acl-$n
  lxc network set net-$n security.acls.default.ingress.action=allow
  lxc network set net-$n security.acls.default.egress.action=allow
done

{ echo "== 4.4 DEPOIS das ACLs"
  lxc exec teste-dev -- bash -c "timeout 3 bash -c '$TESTE' && echo ALCANCOU || echo BLOQUEADO"
  echo "-- saida da app para a internet:"; lxc exec app -- curl -sI https://deb.debian.org | head -1
  echo "-- servico continua no ar:"; curl -skI "https://$VM_IP:8444" | head -1
  echo; lxc network acl show acl-prod; } 2>&1 | tee $EV/04-4-depois.txt
lxc delete -f teste-dev
