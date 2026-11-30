#!/usr/bin/env bash
# Uso: TRILHA=A|B|C ENV=prod|dev ./scripts/deploy.sh
# Le variaveis de .env (EQUIPE, TRILHA, DB_PASS, ADMIN_PASS, VM_IP opcional).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [ -f .env ]; then set -a; . ./.env; set +a; fi

ENV="${ENV:-prod}"
TRILHA="$(echo "${TRILHA:-A}" | tr a-z A-Z)"
EQUIPE="${EQUIPE:?defina EQUIPE no .env}"
DB_PASS="${DB_PASS:?defina DB_PASS no .env}"
ADMIN_PASS="${ADMIN_PASS:-$DB_PASS}"
PROJETO="final-equipe${EQUIPE}"
POOL="pool-final"
IMAGEM="ubuntu:24.04"
VM_IP="${VM_IP:-$(ip -4 route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}' | head -1)}"

if [ "$ENV" = "prod" ]; then
  REDE="net-prod"; SUBNET="10.10.10"; PORTA_HTTP=8081; PORTA_HTTPS=8444; PREFIXO=""
else
  REDE="net-dev"; SUBNET="10.10.20"; PORTA_HTTP=8082; PORTA_HTTPS=8445; PREFIXO="dev-"
fi

# Parametros por trilha. VOLS_APP = "device:volume:caminho" separados por espaco
case "$TRILHA" in
  A) DB_SCRIPT=config-mariadb.sh;  DB_PATH=/var/lib/mysql; DB_NAME=wordpress; DB_USER=wpuser
     VOLS_APP="uploads:vol-uploads:/var/www/html/wp-content/uploads"; MAXBODY=64M;  NGINX=web ;;
  B) DB_SCRIPT=config-postgres.sh; DB_PATH=/dados;         DB_NAME=tarefas;   DB_USER=apiuser
     VOLS_APP="";                                                       MAXBODY=1M;   NGINX=api ;;
  C) DB_SCRIPT=config-mariadb.sh;  DB_PATH=/var/lib/mysql; DB_NAME=nextcloud; DB_USER=ncuser
     VOLS_APP="dados:vol-dados:/srv/nextcloud-data config:vol-config:/var/www/nextcloud/config"
     MAXBODY=512M; NGINX=web ;;
  *) echo "TRILHA invalida (use A, B ou C)"; exit 1 ;;
esac

contexto() {
  lxc project show "$PROJETO" >/dev/null 2>&1 || \
    lxc project create "$PROJETO" -c features.images=false -c features.profiles=false
  lxc project switch "$PROJETO"
}

rede() {
  lxc network show "$REDE" >/dev/null 2>&1 || \
    lxc network create "$REDE" ipv4.address="$SUBNET.1/24" ipv4.nat=true ipv6.address=none
}

storage() {
  lxc storage show "$POOL" >/dev/null 2>&1 || lxc storage create "$POOL" dir
  lxc storage volume show "$POOL" "${PREFIXO}vol-db" >/dev/null 2>&1 || \
    lxc storage volume create "$POOL" "${PREFIXO}vol-db"
  local item vol
  for item in $VOLS_APP; do
    vol="$(echo "$item" | cut -d: -f2)"
    lxc storage volume show "$POOL" "${PREFIXO}${vol}" >/dev/null 2>&1 || \
      lxc storage volume create "$POOL" "${PREFIXO}${vol}"
  done
}

aplicar_perfil() { # arquivo nome
  lxc profile show "$2" >/dev/null 2>&1 || lxc profile create "$2"
  lxc profile edit "$2" < "$1"
}

perfis() {
  local d="profiles/trilha-$(echo "$TRILHA" | tr A-Z a-z)"
  aplicar_perfil profiles/perfil-base.yaml  perfil-base
  aplicar_perfil profiles/perfil-proxy.yaml perfil-proxy
  aplicar_perfil "$d/perfil-app.yaml"       perfil-app
  aplicar_perfil "$d/perfil-db.yaml"        perfil-db
}

criar_instancia() { # nome ip perfil-papel
  local nome="${PREFIXO}$1" ip="$2" papel="$3"
  lxc delete -f "$nome" 2>/dev/null || true
  lxc init "$IMAGEM" "$nome" -p perfil-base -p "$papel"
  lxc config device override "$nome" eth0 network="$REDE" ipv4.address="$ip"
}

iniciar() { # nome
  lxc start "${PREFIXO}$1"
  lxc exec "${PREFIXO}$1" -- cloud-init status --wait >/dev/null || echo "AVISO: cloud-init de $1 terminou com status diferente de 0"
}

enviar_exec() { # instancia script args...
  local inst="${PREFIXO}$1" script="$2"; shift 2
  lxc file push "conf/$script" "$inst/root/$script"
  lxc exec "$inst" -- bash "/root/$script" "$@"
}

criar_db() {
  criar_instancia db "$SUBNET.12" perfil-db
  lxc config device add "${PREFIXO}db" dados disk pool="$POOL" source="${PREFIXO}vol-db" path="$DB_PATH"
  iniciar db
  enviar_exec db "$DB_SCRIPT" "$SUBNET.11" "$DB_NAME" "$DB_USER" "$DB_PASS"
}

criar_app() {
  criar_instancia app "$SUBNET.11" perfil-app
  local item dev vol path
  for item in $VOLS_APP; do
    dev="$(echo "$item" | cut -d: -f1)"; vol="$(echo "$item" | cut -d: -f2)"; path="$(echo "$item" | cut -d: -f3)"
    lxc config device add "${PREFIXO}app" "$dev" disk pool="$POOL" source="${PREFIXO}${vol}" path="$path"
  done
  iniciar app
  case "$TRILHA" in
    A) enviar_exec app instala-wp.sh "$SUBNET.12" "$DB_PASS" "https://$VM_IP:$PORTA_HTTPS" ;;
    B) for f in api.py api.service; do lxc file push "conf/$f" "${PREFIXO}app/root/$f"; done
       enviar_exec app instala-api.sh "$SUBNET.12" "$DB_PASS" ;;
    C) enviar_exec app instala-nextcloud.sh "$SUBNET.12" "$DB_PASS" "$ADMIN_PASS" "$VM_IP:$PORTA_HTTPS" "$SUBNET.10" ;;
  esac
}

criar_proxy() {
  [ -f conf/tls/servico.crt ] || ./scripts/gen-tls.sh "$VM_IP"
  criar_instancia proxy "$SUBNET.10" perfil-proxy
  iniciar proxy
  local tmp; tmp="$(mktemp)"
  sed -e "s#@SUBNET@#$SUBNET#g" -e "s#@HTTPS_PORT@#$PORTA_HTTPS#g" -e "s#@MAXBODY@#$MAXBODY#g" \
      "conf/nginx-$NGINX.conf.tpl" > "$tmp"
  lxc file push "$tmp" "${PREFIXO}proxy/etc/nginx/sites-available/servico"
  rm -f "$tmp"
  lxc file push conf/tls/servico.crt "${PREFIXO}proxy/etc/ssl/certs/servico.crt"
  lxc file push conf/tls/servico.key "${PREFIXO}proxy/etc/ssl/private/servico.key" --mode 0600
  if [ "$TRILHA" = "B" ]; then lxc file push conf/index.html "${PREFIXO}proxy/var/www/html/index.html"; fi
  lxc exec "${PREFIXO}proxy" -- bash -c "ln -sf /etc/nginx/sites-available/servico /etc/nginx/sites-enabled/servico && rm -f /etc/nginx/sites-enabled/default && nginx -t && systemctl reload nginx"
  lxc config device add "${PREFIXO}proxy" porta-http  proxy listen=tcp:0.0.0.0:$PORTA_HTTP  connect=tcp:127.0.0.1:80
  lxc config device add "${PREFIXO}proxy" porta-https proxy listen=tcp:0.0.0.0:$PORTA_HTTPS connect=tcp:127.0.0.1:443
}

main() {
  contexto
  rede; storage; perfis
  criar_db
  criar_app
  criar_proxy
  echo "Ambiente $ENV (trilha $TRILHA) no ar: https://$VM_IP:$PORTA_HTTPS  (http://$VM_IP:$PORTA_HTTP redireciona)"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then main "$@"; fi
