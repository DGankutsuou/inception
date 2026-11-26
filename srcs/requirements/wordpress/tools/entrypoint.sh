#!/bin/bash
set -e

[ -f "/run/secrets/db_password" ] && MYSQL_PASSWORD=$(cat /run/secrets/db_password)
[ -f "/run/secrets/wp_passwords" ] && source /run/secrets/wp_passwords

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
		--dbhost="mariadb:3306" \
		--allow-root

	wp core install \
		--url="https://${DOMAIN_NAME}" \
		--title="${WP_TITLE}" \
		--admin_user="${WP_ADMIN_USER}" \
		--admin_password="${WP_ADMIN_PASSWORD}" \
		--admin_email="${WP_ADMIN_EMAIL}" \
		--skip-email \
		--allow-root

	wp user create \
		"${WP_USER}" \
		"${WP_USER_EMAIL}" \
		--role="author" \
		--user_pass="${WP_USER_PASSWORD}" \
		--allow-root
fi

if ! wp plugin is-installed redis-cache --allow-root; then
	echo "Installing and enabling Redis Object Cache..."
	wp config set WP_REDIS_HOST redis --allow-root
	wp config set WP_REDIS_PORT 6379 --raw --allow-root
	wp config set WP_CACHE true --raw --allow-root
	wp plugin install redis-cache --activate --allow-root
	wp redis enable --allow-root
fi

chown -R www-data:www-data /var/www/html
chmod -R g+w /var/www/html

exec php-fpm8.2 -F
