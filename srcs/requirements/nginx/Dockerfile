FROM debian:bookworm

RUN apt-get update -y && apt-get install -y --no-install-recommends \
    nginx \
    openssl \
    && rm -rf /var/lib/apt/lists/*
    # deleted the ~25 MB made through update

RUN mkdir -p /etc/nginx/ssl && \
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/nginx/ssl/inception.key \
    -out /etc/nginx/ssl/inception.crt \
    -subj "/C=MA/ST=Benguerir/L=Benguerir/O=42/OU=1337/CN=aabouriz.42.fr"

COPY conf/nginx.conf /etc/nginx/sites-available/default

EXPOSE 443

ENTRYPOINT ["nginx"]

CMD ["-g", "daemon off;"]
