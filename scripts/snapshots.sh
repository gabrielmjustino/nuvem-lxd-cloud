#!/usr/bin/env bash
# Fase 6. Uso: ./scripts/snapshots.sh criar | restaurar | backup | importar | agendar
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [ -f .env ]; then set -a; . ./.env; set +a; fi
lxc project switch "final-equipe${EQUIPE:?}"
TRILHA="$(echo "${TRILHA:-A}" | tr a-z A-Z)"; POOL=pool-final; EV=docs/evidencias; BK=~/backup
case "$TRILHA" in A) VOLS="vol-db vol-uploads";; B) VOLS="vol-db";; C) VOLS="vol-db vol-dados vol-config";; esac
COM_APP=1; if [ "$TRILHA" = "B" ]; then COM_APP=0; fi

case "${1:-}" in
 criar)
  lxc snapshot db snap-instancia 2>/dev/null || echo "snap-instancia ja existe"
  for v in $VOLS; do lxc storage volume snapshot $POOL $v snap-volume; done
  { lxc info db | sed -n '/Snapshots/,$p'
    for v in $VOLS; do lxc storage volume info $POOL $v | sed -n '/Snapshots/,$p'; done; } | tee $EV/06-snapshots.txt
  echo ">> Agora simule o desastre (apague post/tarefas/arquivos), tire o print, e rode: $0 restaurar" ;;
 restaurar)  # instancias paradas durante a restauracao
  lxc stop db; if [ $COM_APP = 1 ]; then lxc stop app; fi
  for v in $VOLS; do lxc storage volume restore $POOL $v snap-volume; done
  lxc start db; if [ $COM_APP = 1 ]; then lxc start app; fi
  lxc list | tee $EV/06-restaurado.txt
  echo ">> Confira que o conteudo voltou e tire o print 'depois da restauracao'." ;;
 backup)
  mkdir -p $BK
  lxc export db $BK/db.tar.gz --instance-only
  for v in $VOLS; do lxc storage volume export $POOL $v $BK/$v.tar.gz; done
  ls -lh $BK | tee $EV/06-backup.txt ;;
 importar)
  lxc import $BK/db.tar.gz db-restaurado
  lxc storage volume import $POOL $BK/vol-db.tar.gz vol-db-restaurado
  lxc list; lxc storage volume list $POOL | tee $EV/06-importado.txt ;;
 agendar)
  lxc config set db snapshots.schedule="@daily" snapshots.expiry=7d
  for v in $VOLS; do lxc storage volume set $POOL $v snapshots.schedule="@daily" snapshots.expiry=7d; done ;;
 *) echo "Uso: $0 criar|restaurar|backup|importar|agendar"; exit 1 ;;
esac
