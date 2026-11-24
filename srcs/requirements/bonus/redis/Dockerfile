FROM debian:bookworm

RUN apt-get update -y && apt-get install -y --no-install-recommends \
  redis-server && \
  rm -rf /var/lib/apt/lists/*

EXPOSE 6379

ENTRYPOINT [ "redis-server" ]

CMD [ \
  "--daemonize", "no", \
  "--protected-mode", "no", \
  "--bind", "0.0.0.0", \
  "--maxmemory", "256mb", \
  "--maxmemory-policy", "allkeys-lru" \
  ]