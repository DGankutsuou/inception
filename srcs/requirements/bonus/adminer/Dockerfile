FROM debian:bookworm

RUN apt-get update -y && apt-get install -y --no-install-recommends \
  php-cli \
  php-mysql \
  curl \
  ca-certificates \
  && mkdir -p /var/www/html/adminer \
  && curl -fsSL https://github.com/vrana/adminer/releases/download/v6.3.1/adminer-6.3.1.php \
    -o /var/www/html/adminer/index.php \
  && chmod 644 /var/www/html/adminer/index.php \
  && rm -rf /var/lib/apt/lists/*

USER www-data

EXPOSE 8080

ENTRYPOINT [ "php" ]
CMD [ "-S", "0.0.0.0:8080", "-t", "/var/www/html" ]