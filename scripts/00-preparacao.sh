#!/usr/bin/env bash
# Fase 0: conferencia, teste de VM leve e projeto LXD. Saidas em docs/evidencias/
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [ -f .env ]; then set -a; . ./.env; set +a; fi
EV=docs/evidencias
{ lxc version; free -h; } | tee $EV/00-versao-memoria.txt
lxc project list; lxc storage list; lxc network list; df -h /
{
  ls -l /dev/kvm
  if lxc launch ubuntu:24.04 vm-teste --vm -c limits.memory=1GiB; then
    echo "aguardando IPv4..."; for i in $(seq 1 30); do lxc list vm-teste -c 4 --format csv | grep -q . && break; sleep 5; done
    lxc list vm-teste
    echo "kernel host:"; uname -r
    echo "kernel VM:";   lxc exec vm-teste -- uname -r
  else
    echo "ERRO ao iniciar VM leve: documente e avise o professor (siga so com containers)."
  fi
} 2>&1 | tee $EV/00-vm-leve.txt
lxc delete -f vm-teste 2>/dev/null || true
if ! lxc project show "final-equipe${EQUIPE:?}" >/dev/null 2>&1; then
  lxc project create "final-equipe${EQUIPE}" -c features.images=false -c features.profiles=false
fi
lxc project list | tee $EV/00-projetos.txt
