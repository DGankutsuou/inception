#!/bin/bash
set -e

[ -f /run/secrets/db_password ] && MYSQL_PASSWORD=$(cat /run/secrets/db_password)
[ -f /run/secrets/credentials ] && source /run/secrets/credentials

for i in $(seq 1 30); do
	if mariadb-admin ping -h mariadb -u "${MYSQL_USER}" -p"${MYSQL_PASSWORD}" --silent; then
		echo "MariaDB is ready!"
		break
	fi
	echo "Waiting for MariaDB... ($i/30)"
	sleep 1
done


