FROM debian:bookworm

RUN apt-get update -y && apt-get install -y --no-install-recommends \
	php-fpm \
	php-mysql \
	php-redis \
	curl \
	mariadb-client \
  ca-certificates \
	&& rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
	-o /usr/local/bin/wp && \
	chmod +x /usr/local/bin/wp

RUN sed -i "s|listen = /run/php/php8.2-fpm.sock|listen = 9000|g" \
	/etc/php/8.2/fpm/pool.d/www.conf && \
	mkdir -p /run/php

WORKDIR /var/www/html

COPY tools/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
