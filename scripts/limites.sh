#!/usr/bin/env bash
# Fase 8.2: prova de que os limites do profile valem
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [ -f .env ]; then . ./.env; lxc project switch "final-equipe${EQUIPE}"; fi
{ echo "nproc:"; lxc exec app -- nproc
  echo "free -m:"; lxc exec app -- free -m
  echo "kernel host:"; uname -r; echo "kernel container app:"; lxc exec app -- uname -r; } | tee docs/evidencias/08-limites.txt
echo ">> Rode ./scripts/monitor.sh em outro terminal; gerando 20s de carga em 'app'..."
lxc exec app -- timeout 20 sh -c 'yes > /dev/null' || true
