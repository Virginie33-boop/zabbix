
#!/bin/bash

# Script d'installation de Zabbix 7.2 sur Debian 12 avec Nginx et MariaDB
set -e

# Variables
ZABBIX_DB_PASSWORD="z@bbiX47!"
ZABBIX_SERVER_CONF="/etc/zabbix/zabbix_server.conf"
NGINX_CONF="/etc/nginx/sites-available/zabbix.conf"
DOMAIN_OR_IP="192.168.50.4"

echo "🔧 Étape 1 : Installation du dépôt Zabbix"
wget https://repo.zabbix.com/zabbix/7.2/release/debian/pool/main/z/zabbix-release/zabbix-release_latest_7.2+debian12_all.deb
dpkg -i zabbix-release_latest_7.2+debian12_all.deb
apt update

echo "📦 Étape 2 : Installation des paquets nécessaires"
apt install -y mariadb-server zabbix-server-mysql zabbix-frontend-php zabbix-nginx-conf \
zabbix-sql-scripts zabbix-agent php php-mysql php-fpm php-xml \
php-bcmath php-mbstring php-gd php-ldap

echo "🗄️ Étape 3 : Création de la base de données MariaDB"
systemctl start mariadb
mysql -uroot <<EOF
CREATE DATABASE zabbix CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
CREATE USER 'zabbix'@'localhost' IDENTIFIED BY '${ZABBIX_DB_PASSWORD}';
GRANT ALL PRIVILEGES ON zabbix.* TO 'zabbix'@'localhost';
SET GLOBAL log_bin_trust_function_creators = 1;
FLUSH PRIVILEGES;
EOF

echo "📥 Étape 4 : Importation du schéma Zabbix"
zcat /usr/share/doc/zabbix-sql-scripts/mysql/create.sql.gz | mysql -uzabbix -p${ZABBIX_DB_PASSWORD} zabbix

mysql -uroot <<EOF
SET GLOBAL log_bin_trust_function_creators = 0;
EOF

echo "🔐 Étape 5 : Configuration du mot de passe MySQL"
sed -i "s|# DBPassword=.*|DBPassword=${ZABBIX_DB_PASSWORD}|" $ZABBIX_SERVER_CONF

echo "🌐 Étape 6 : Configuration de Nginx"
cp /etc/zabbix/nginx.conf $NGINX_CONF
sed -i "s|listen .*|listen 8080;|" $NGINX_CONF
sed -i "s|server_name .*|server_name ${DOMAIN_OR_IP};|" $NGINX_CONF

ln -s $NGINX_CONF /etc/nginx/sites-enabled/zabbix.conf
rm -f /etc/nginx/sites-enabled/default
nginx -t

echo "🧾 Étape 7 : Attribution des droits"
chown -R www-data:www-data /etc/zabbix /usr/share/zabbix

echo "🚀 Étape 8 : Redémarrage et activation des services"
systemctl restart zabbix-server zabbix-agent nginx php8.2-fpm mariadb
systemctl enable zabbix-server zabbix-agent nginx php8.2-fpm mariadb

echo "✅ Installation terminée ! Accédez à l'interface Web : http://${DOMAIN_OR_IP}:8080"