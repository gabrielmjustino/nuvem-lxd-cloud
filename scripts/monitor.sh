#!/usr/bin/env bash
# Painel simples. Ctrl+C para sair.
D="$(dirname "$0")/.."
if [ -f "$D/.env" ]; then . "$D/.env"; lxc project switch "final-equipe${EQUIPE}" 2>/dev/null; fi
while true; do
  clear
  date
  lxc list -c ns4mDu
  echo
  echo "Metricas brutas (amostra):"
  lxc query /1.0/metrics | grep -E 'cpu_seconds_total|memory_MemAvailable_bytes|filesystem_avail_bytes' | head -12
  sleep 5
done
