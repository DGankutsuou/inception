#!/bin/bash
set -e

[ -f "/run/secrets/db_password" ] && MYSQL_PASSWORD=$(cat /run/secrets/db_password)
[ -f "/run/secrets/credentials" ] && source /run/secrets/credentials

for i in $(seq 1 30); do
	if mariadb-admin ping -h mariadb -u "${MYSQL_USER}" -p"${MYSQL_PASSWORD}" --silent; then
		echo "MariaDB is ready!"
		break
	fi
	echo "Waiting for MariaDB... ($i/30)"
	sleep 1
done

if [ ! -f "/var/www/html/wp-config.php" ]; then
	echo "First boot: Downloading and configuring WordPress..."

	if [ ! -f "/var/www/html/wp-load.php" ]; then
		wp core download --allow-root
	fi

	wp config create \
		--dbname="${MYSQL_DATABASE}" \
		--dbuser="${MYSQL_USER}" \
		--dbpass="${MYSQL_PASSWORD}" \
		--dbpass=mariadb:3306 \
		--allow-root

	wp core install \
		--url="https://${DOMAIN_NAME}" \
		--title="${WP_TITLE}" \
		--dbpass="${MYSQL_PASSWORD}" \
		--admin_user="${WP_ADMIN_USER}" \
		--admin_password="${WP_ADMIN_PASSWORD}" \
		--admin_email="${WP_ADMIN_EMAIL}" \
		--skip-email \
		--allow-root

	wp user create \
		"${WP_USER}" \
		"${WP_USER_EMAIL}" \
		--role=author \
		--user_pass="${WP_USER_PASSWORD}" \
		--allow-root
fi

chown -R www-data:www-data /var/www/html

exec php-fpm8.2 -F
