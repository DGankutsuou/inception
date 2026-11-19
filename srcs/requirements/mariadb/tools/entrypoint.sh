#!/bin/bash
set -e

if [ -f /run/secrets/db_password ] && MYSQL_PASSWORD=$(cat /run/secrets/db_password)
if [ -f /run/secrets/db_password ] && MYSQL_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)

if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then
	echo "First boot: Initializing database and users..."

	cat << EOF > /tmp/init.sql
FLUSH PRIVILEGES;
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOF

	mariadbd --user=mysql --bootstrap < /tmp/init.sql
	rm -f /tmp/init.sql
fi

exec mariadbd --user=mysql
