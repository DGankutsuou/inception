#!/bin/bash
set -e

[ -f /run/secrets/credentials ] && source /run/secrets/credentials

if ! id "${FTP_USER}" &>/dev/null; then
  echo "Creating FTP user: ${FTP_USER}..."
  useradd -M -d /var/www/html -s /bin/bash -g www-data "${FTP_USER}"
  echo "${FTP_USER}:${FTP_PASSWORD}" | chpasswd
  echo "${FTP_USER}" > /etc/vsftpd.userlist
fi

echo "Configuring /var/www/html ownership and permissions..."
chown -R www-data:www-data /var/www/html
chmod -R g+w /var/www/html

exec /usr/sbin/vsftpd /etc/vsftpd.conf