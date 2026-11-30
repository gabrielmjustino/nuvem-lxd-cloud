#!/usr/bin/env bash
# Fase 1 (o deploy.sh tambem cria isso se faltar). Evidencias em docs/evidencias/
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
EV=docs/evidencias
lxc network show net-prod >/dev/null 2>&1 || lxc network create net-prod ipv4.address=10.10.10.1/24 ipv4.nat=true ipv6.address=none
lxc network show net-dev  >/dev/null 2>&1 || lxc network create net-dev  ipv4.address=10.10.20.1/24 ipv4.nat=true ipv6.address=none
lxc storage show pool-final >/dev/null 2>&1 || lxc storage create pool-final dir
lxc network list | tee $EV/01-network-list.txt
lxc network show net-prod | tee $EV/01-network-show-net-prod.txt
lxc storage info pool-final | tee $EV/01-storage-info.txt
