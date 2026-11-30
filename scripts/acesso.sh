#!/usr/bin/env bash
# Fase 5.1/5.2: API HTTPS do LXD e perfis admin/operador
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [ -f .env ]; then set -a; . ./.env; set +a; fi
EQUIPE="${EQUIPE:?}"; EV=docs/evidencias
lxc config set core.https_address :8443
echo ">> Token do admin (use no navegador para confiar o certificado em https://<IP-DA-VM>:8443):"
lxc config trust add --name "admin-equipe${EQUIPE}"
TOKEN=$(lxc config trust add --name "operador-equipe${EQUIPE}" --restricted --projects "final-equipe${EQUIPE}" | tail -n1)
lxc remote add operador https://127.0.0.1:8443 --token "$TOKEN"
{ echo "== permitido:"; lxc list operador: --project "final-equipe${EQUIPE}"
  echo "== negado:";    lxc list operador: --project default
  echo "== trust list"; lxc config trust list; } 2>&1 | tee $EV/05-operador.txt
