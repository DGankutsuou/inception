FROM debian:bookworm

ARG PORTAINER_VERSION=2.45.4

RUN apt-get update -y && apt-get install -y --no-install-recommends \
  curl \
  ca-certificates \
  && curl -fsSL "https://github.com/portainer/portainer/releases/download/${PORTAINER_VERSION}/portainer-${PORTAINER_VERSION}-linux-amd64.tar.gz" \
    -o /tmp/portainer.tar.gz \
  && tar -xzf /tmp/portainer.tar.gz -C /opt \
  && rm -f /tmp/portainer.tar.gz \
  && mkdir -p /data \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/portainer

EXPOSE 9000

ENTRYPOINT [ "/opt/portainer/portainer" ]
CMD [ \
  "-H", "unix:///var/run/docker.sock", \
  "--data=/data", \
  "--http-enabled", \
  "--base-url=/portainer", \
  "--trusted-origins=https://aabouriz.42.fr" \
]