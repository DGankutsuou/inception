FROM debian:bookworm

RUN apt-get update -y && apt-get install -y --no-install-recommends \
    lighttpd \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /var/www/html

COPY conf/lighttpd.conf /etc/lighttpd/lighttpd.conf
COPY html/index.html /var/www/html/index.html
RUN chmod 644 /etc/lighttpd/lighttpd.conf /var/www/html/index.html

USER www-data

EXPOSE 8080

ENTRYPOINT [ "lighttpd" ]
CMD [ "-D", "-f", "/etc/lighttpd/lighttpd.conf" ]