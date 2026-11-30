#!/usr/bin/env bash
# Uso: instala-wp.sh <DB_HOST> <DB_PASS> <URL> [DB_NAME] [DB_USER]
set -euo pipefail
DB_HOST="$1"; DB_PASS="$2"; URL="$3"; DB_NAME="${4:-wordpress}"; DB_USER="${5:-wpuser}"
cd /tmp
curl -sLO https://wordpress.org/latest.tar.gz
tar xzf latest.tar.gz
rm -f /var/www/html/index.html
cp -a wordpress/. /var/www/html/
cp /var/www/html/wp-config-sample.php /var/www/html/wp-config.php
sed -i "s/database_name_here/${DB_NAME}/; s/username_here/${DB_USER}/; s/password_here/${DB_PASS}/; s/'localhost'/'${DB_HOST}'/" /var/www/html/wp-config.php
sed -i "1a define('WP_SITEURL','${URL}');" /var/www/html/wp-config.php
sed -i "1a define('WP_HOME','${URL}');" /var/www/html/wp-config.php
echo 'SetEnvIf X-Forwarded-Proto https HTTPS=on' > /etc/apache2/conf-available/proxyhttps.conf
a2enconf proxyhttps
chown -R www-data:www-data /var/www/html
systemctl restart apache2
