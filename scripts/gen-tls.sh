#!/usr/bin/env bash
# Gera CA propria e certificado do servico. Uso: ./scripts/gen-tls.sh <IP-DA-VM>
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
IP="${1:?informe o IP da VM}"; EQUIPE="${EQUIPE:-1}"
mkdir -p conf/tls && cd conf/tls
if [ ! -f ca.key ]; then
  openssl genrsa -out ca.key 4096
  openssl req -x509 -new -key ca.key -sha256 -days 365 -subj "/CN=CA da Equipe ${EQUIPE}" -out ca.crt
fi
openssl genrsa -out servico.key 2048
openssl req -new -key servico.key -subj "/CN=servico.lab" -out servico.csr
printf "subjectAltName=DNS:servico.lab,IP:%s\n" "$IP" > san.ext
openssl x509 -req -in servico.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out servico.crt -days 365 -sha256 -extfile san.ext
echo "Certificados em conf/tls/. Importe ca.crt como autoridade confiavel no navegador."
