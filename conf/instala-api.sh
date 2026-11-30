#!/usr/bin/env bash
# Uso: instala-api.sh <DB_HOST> <DB_PASS>
set -euo pipefail
DB_HOST="$1"; DB_PASS="$2"
mkdir -p /opt/api
python3 -m venv /opt/api/venv
/opt/api/venv/bin/pip install --quiet fastapi uvicorn psycopg2-binary
cp /root/api.py /opt/api/api.py
sed -e "s#@DB_HOST@#${DB_HOST}#" -e "s#@DB_PASS@#${DB_PASS}#" /root/api.service > /etc/systemd/system/api.service
systemctl daemon-reload
systemctl enable --now api
systemctl restart api
