#!/usr/bin/env bash
# Uso: ENV=prod ./scripts/destroy.sh [--volumes]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [ -f .env ]; then set -a; . ./.env; set +a; fi
ENV="${ENV:-prod}"
lxc project switch "final-equipe${EQUIPE:?defina EQUIPE no .env}"
if [ "$ENV" = "prod" ]; then PREFIXO=""; else PREFIXO="dev-"; fi
for i in proxy app db; do lxc delete -f "${PREFIXO}$i" 2>/dev/null || true; done
echo "Instancias removidas. Os volumes foram mantidos (use --volumes para apaga-los)."
if [ "${1:-}" = "--volumes" ]; then
  for v in $(lxc storage volume list pool-final -c n --format csv | grep "^${PREFIXO}vol-"); do
    lxc storage volume delete pool-final "$v"
  done
fi
