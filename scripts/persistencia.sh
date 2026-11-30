#!/usr/bin/env bash
# Fase 3.5: prova de persistencia. Uso: ./scripts/persistencia.sh [db|app]
# Antes de rodar, crie dados (post, tarefas ou arquivos) e tire o print "antes".
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source ./deploy.sh        # so carrega as funcoes (nao executa main)
EV=docs/evidencias
contexto
ALVO="${1:-db}"
lxc list | tee $EV/03-lxc-list-antes.txt
if [ "$TRILHA" = "B" ]; then curl -sk "https://$VM_IP:$PORTA_HTTPS/api/tarefas" > $EV/antes.json; fi
lxc delete -f "${PREFIXO}${ALVO}"
lxc list | tee $EV/03-lxc-list-sem-$ALVO.txt
lxc storage volume list "$POOL" | tee $EV/03-volumes-sobreviveram.txt
if [ "$ALVO" = "db" ]; then criar_db; else criar_app; fi
lxc list | tee $EV/03-lxc-list-depois.txt
if [ "$TRILHA" = "B" ]; then
  curl -sk "https://$VM_IP:$PORTA_HTTPS/api/tarefas" > $EV/depois.json
  diff $EV/antes.json $EV/depois.json && echo "DADOS PRESERVADOS"
else
  echo "Recarregue https://$VM_IP:$PORTA_HTTPS e tire o print 'depois' (post/imagem ou arquivos continuam la)."
fi
