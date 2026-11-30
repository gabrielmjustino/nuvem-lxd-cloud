#!/usr/bin/env bash
# Fase 5.3: evidencias do TLS
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
EV=docs/evidencias
{ curl --cacert conf/tls/ca.crt --resolve servico.lab:8444:127.0.0.1 -sI https://servico.lab:8444 | head -1
  openssl x509 -in conf/tls/servico.crt -noout -text | head -20; } | tee $EV/05-tls.txt
