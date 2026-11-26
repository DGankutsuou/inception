# Developer Documentation (`DEV_DOC.md`)

This document is the technical reference for setting up the **Inception** development environment from scratch, building and operating the Docker Compose stack, debugging containers, and understanding data storage and persistence.

---

## 1. Environment Setup From Scratch

### Prerequisites

Install the following on a Linux Virtual Machine:
- **Docker Engine** (`dockerd`) and **Docker Compose v2** (`docker compose` — the modern Go CLI plugin, replacing the deprecated Python `docker-compose` v1).
- **GNU Make** (`make`).
- Your user added to the `docker` group (`sudo usermod -aG docker $USER`, then log out and back in).

### Step 1 — Configure Local Domain Resolution (`/etc/hosts`)

Linux checks `/etc/hosts` **before** querying external DNS (`/etc/nsswitch.conf` -> `hosts: files dns`). Add the project domain:

```bash
echo "127.0.0.1 aabouriz.42.fr" | sudo tee -a /etc/hosts
```

### Step 2 — Create `srcs/.env`

`srcs/.env` holds non-sensitive runtime configuration (ignored by Git via `.gitignore`). Create `srcs/.env` with:

```env
DOMAIN_NAME=aabouriz.42.fr

# MariaDB setup
MYSQL_DATABASE=wordpress
MYSQL_USER=aabouriz

# WordPress setup (admin username must NOT contain admin/Admin/administrator/Administrator)
WP_TITLE=Inception42
WP_ADMIN_USER=aabouriz
WP_ADMIN_EMAIL=aabouriz@student.1337.ma
WP_USER=usernormal
WP_USER_EMAIL=usernormal@student.1337.ma

# FTP setup
FTP_USER=ftpuser
```

### Step 3 — Create Local Docker Secrets (`secrets/`)

Docker Secrets are mounted read-only inside containers at `/run/secrets/<secret_name>`. Create the `secrets/` directory (also ignored by Git) and restrict permissions to `600`:

```bash
mkdir -p secrets

# Raw single-value secrets (use printf to avoid trailing spaces/newlines)
printf 'YourDbPassword'     > secrets/db_password.txt
printf 'YourDbRootPassword' > secrets/db_root_password.txt
printf 'YourFtpPassword'    > secrets/ftp_password.txt

# WordPress credentials file (sourced by wordpress entrypoint.sh)
cat << 'EOF' > secrets/wp_passwords.txt
WP_ADMIN_PASSWORD=YourWpAdminPassword
WP_USER_PASSWORD=YourWpUserPassword
EOF

chmod 600 secrets/*
```

> **Security Rule:** Never commit `srcs/.env` or `secrets/` to Git. Deleting a previously committed secret in a later commit does **not** erase it from Git history. Always verify with `git ls-files` before pushing.

---

## 2. Building & Launching With Makefile and Docker Compose

The root `Makefile` wraps `docker compose -f srcs/docker-compose.yml` and ensures host bind-backing directories exist under `/home/aabouriz/data/` before starting Compose:

```bash
make          # Equivalent to: mkdir -p /home/aabouriz/data/{mariadb,wordpress,portainer} && docker compose -f srcs/docker-compose.yml up -d --build
```

*(Note: `srcs/docker-compose.yml` intentionally omits the top-level `version:` key because it is deprecated in the modern Compose v2 specification.)*

### Understanding Rebuild vs Recreate vs Restart

Knowing which command applies which change prevents common pitfalls during development:

| Command | Updates `srcs/.env` / `docker-compose.yml`? | Updates `Dockerfile` or `COPY`'d Configs (`nginx.conf`, `entrypoint.sh`, `lighttpd.conf`)? |
| :--- | :---: | :---: |
| `docker compose -f srcs/docker-compose.yml restart <svc>` | **No** (restarts existing container as-is) | **No** |
| `docker compose -f srcs/docker-compose.yml up -d <svc>` | **Yes** (recreates container with new env/config) | **No** (reuses existing image) |
| `docker compose -f srcs/docker-compose.yml up -d --build <svc>` | **Yes** | **Yes** (rebuilds image & recreates container) |

### Service Implementation Reference

| Service | Base & Build Details | Key Runtime Mechanics |
| :--- | :--- | :--- |
| **`mariadb`** | `debian:bookworm` + `mariadb-server`, `sed` replaces `bind-address = 127.0.0.1` -> `0.0.0.0` in `50-server.cnf`. | OS user `mysql` owns `/var/lib/mysql`; SQL user `MYSQL_USER@'%'` accesses `wordpress` over `inception_net`, while `root@localhost` stays container-local. First boot runs `mariadb-install-db` + `mariadbd --user=mysql --bootstrap < /tmp/init.sql` (one-shot offline SQL init with `FLUSH PRIVILEGES;`), then `exec mariadbd --user=mysql` as PID 1. |
| **`wordpress`** | `debian:bookworm` + `php-fpm`, `php-mysql`, `php-redis`, `mariadb-client`, `wp-cli.phar`. Switches PHP-FPM from Unix socket to TCP `listen = 9000`. | Waits for MariaDB via `mariadb-admin ping`, runs `wp core download`, `wp config create`, `wp core install`, `wp user create`, installs & activates `redis-cache`, and runs `wp redis enable` (creates `/var/www/html/wp-content/object-cache.php`). Sets ownership (`chown -R www-data:www-data`) so PHP-FPM workers can write media/plugins, then `exec php-fpm8.2 -F` as PID 1. |
| **`nginx`** | `debian:bookworm` + `nginx`, `openssl` (generates self-signed RSA-2048 cert for `aabouriz.42.fr`). Copies `nginx.conf` to `/etc/nginx/sites-available/default` (Debian's pre-existing symlink `/etc/nginx/sites-enabled/default` loads it and replaces the default port-80 site). | Runs `ENTRYPOINT ["nginx"]` + `CMD ["-g", "daemon off;"]` as PID 1. Listens on `443 ssl` (`TLSv1.2 TLSv1.3`). Mounts `wordpress_data` at the identical `/var/www/html` path so static assets are served directly and `SCRIPT_FILENAME` matches inside `wordpress`. Uses `try_files $uri $uri/ /index.php?$args;` for WordPress permalinks, `^~` prefix blocks to prevent `location ~ \.php$` from hijacking `/adminer/*.php`, trailing slash on `proxy_pass` where prefix stripping is needed (`/stcalc/`, `/portainer/`), no trailing slash on `/adminer/` (served from `/var/www/html/adminer/index.php`), and HTTP/1.1 `Upgrade` + `Connection` + `proxy_read_timeout 86400` for Portainer WebSockets. |
| **`redis`** | `debian:bookworm` + `redis-server`. | Runs `redis-server --daemonize no --protected-mode no --bind 0.0.0.0 --maxmemory 256mb --maxmemory-policy allkeys-lru` as PID 1. Safe without auth because port `6379` is **never** published to the host. |
| **`ftp`** | `debian:bookworm` + `vsftpd`. Creates `/var/run/vsftpd/empty` (`secure_chroot_dir`). | Creates `FTP_USER` in group `www-data` with shell `/bin/bash` (must be in `/etc/shells` for PAM). Runs `exec /usr/sbin/vsftpd /etc/vsftpd.conf` (`background=NO`). Uses passive mode (`21100–21110`, `pasv_address=127.0.0.1`), `chroot_local_user=YES` + `allow_writeable_chroot=YES` (avoids `500 OOPS`), and `local_umask=002` so files remain group-writable by WordPress (`www-data`). |
| **`static`** | `debian:bookworm` + `lighttpd`. Drops privileges to `USER www-data`. | Listens on unprivileged port `8080` (`<1024` requires root) and runs `lighttpd -D -f /etc/lighttpd/lighttpd.conf` (`-D` = foreground PID 1). |
| **`adminer`** | `debian:bookworm` + `php-cli`, `php-mysql`, official `adminer-6.3.1.php` at `/var/www/html/adminer/index.php`. Drops to `USER www-data`. | Runs `php -S 0.0.0.0:8080 -t /var/www/html` in foreground as PID 1. Connects to `mariadb:3306` over `inception_net` without mounting any volumes. |
| **`portainer`** | `debian:bookworm`, downloads official Portainer `2.45.4` Linux tarball from GitHub into `/opt/portainer`. | Runs `/opt/portainer/portainer` with `-H unix:///var/run/docker.sock`, `--data=/data`, `--http-enabled` (opens internal port `9000`), `--base-url=/portainer` (prefixes frontend asset URLs), and `--trusted-origins=https://aabouriz.42.fr` (passes CSRF checks behind NGINX). |

---

## 3. Container, Network, Volume & Debugging Commands

### Container Lifecycle & Inspection

```bash
# List running services and published ports
docker compose -f srcs/docker-compose.yml ps
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

# Verify PID 1 inside any container (works even if 'ps' is not installed!)
docker top mariadb
docker exec mariadb cat /proc/1/comm
docker exec wordpress tr '\0' ' ' < /proc/1/cmdline && echo

# Verify custom network membership and container internal IPs
docker network inspect srcs_inception_net

# Verify named volumes (proves they are Docker Named Volumes, NOT bind mounts!)
docker volume ls
docker volume inspect srcs_wordpress_data
docker inspect mariadb --format '{{json .Mounts}}'
```

### Logs & Crash-Loop Debugging

```bash
# Follow logs for a single service or the entire stack
docker compose -f srcs/docker-compose.yml logs -f wordpress
docker compose -f srcs/docker-compose.yml logs --tail=50

# Debug a container stuck in a crash loop (when 'docker exec' fails!)
docker run --rm -it --entrypoint /bin/bash wordpress:v1337
```

### Quick Troubleshooting Matrix

| Symptom | Most Likely Cause | First Diagnostic / Fix Command |
| :--- | :--- | :--- |
| **`502 Bad Gateway`** | Upstream (`wordpress:9000`, `adminer:8080`, etc.) is down, OR Nginx cached an old container IP after `--force-recreate`. | `docker compose -f srcs/docker-compose.yml logs wordpress` / quick DNS refresh: `docker exec nginx nginx -s reload` |
| **Plain text `File not found.`** | PHP-FPM was reached, but `SCRIPT_FILENAME` doesn't exist inside `wordpress` (volume mount path mismatch or empty `/var/www/html`). | `docker exec wordpress ls -la /var/www/html` |
| **`Error establishing a database connection`** | MariaDB not ready, wrong password in `secrets/db_password.txt`, or user host mismatch. | `docker compose -f srcs/docker-compose.yml logs mariadb` |
| **`ERR_CONNECTION_REFUSED`** | `nginx` container stopped or port `443` not published. | `docker ps` & `ss -tulpn \| grep 443` |
| **Portainer locked out ("timed out for security")** | >5 minutes elapsed on fresh install before creating the initial admin user. | `docker restart portainer` |

### Service-Specific Developer Commands

```bash
# MariaDB — interactive SQL shell
docker exec -it mariadb mariadb -u aabouriz -p wordpress
# Useful SQL checks inside MariaDB:
#   SHOW DATABASES;
#   USE wordpress;
#   SHOW TABLES;
#   SELECT user_login, user_email FROM wp_users;
#   SELECT ID, post_title FROM wp_posts WHERE post_type='post';
#   SELECT comment_author, comment_content FROM wp_comments;

# WordPress — WP-CLI operations
docker exec wordpress wp user list --allow-root
docker exec wordpress wp user set-role usernormal editor --allow-root
docker exec wordpress wp plugin list --allow-root
docker exec wordpress wp redis status --allow-root

# Redis — live cache verification & flush
docker exec redis redis-cli ping
docker exec redis redis-cli monitor
docker exec redis redis-cli info stats | grep keyspace
docker exec redis redis-cli FLUSHALL

# NGINX — validate config syntax & reload gracefully (re-resolves DNS without downtime)
docker exec nginx nginx -t
docker exec nginx nginx -s reload

# Lighttpd — validate config syntax
docker exec static lighttpd -t -f /etc/lighttpd/lighttpd.conf

# Clean up unused Docker artifacts (keeps volumes; -a deletes ALL unused images including debian:bookworm; -f skips prompt)
docker system prune -af
```

---

## 4. Data Storage & Persistence

### Volume Map

All persistent state is stored in **Docker Named Volumes** backed by dedicated host directories under `/home/aabouriz/data/`:

| Docker Named Volume | Host Storage Path | Container Mount Point(s) | Stored Data |
| :--- | :--- | :--- | :--- |
| `mariadb_data` | `/home/aabouriz/data/mariadb` | `mariadb:/var/lib/mysql` | MariaDB system tables, `wordpress` database, posts, comments, users |
| `wordpress_data` | `/home/aabouriz/data/wordpress` | `wordpress:/var/www/html`<br>`nginx:/var/www/html`<br>`ftp:/var/www/html` | WordPress core PHP files, `wp-config.php`, themes, plugins (`redis-cache`, `object-cache.php`), uploaded media, FTP uploads |
| `portainer_data` | `/home/aabouriz/data/portainer` | `portainer:/data` | Portainer SQLite/BoltDB state, admin credentials, environment configuration |

*(Note: `portainer` also mounts `/var/run/docker.sock:/var/run/docker.sock` to communicate with the host Docker Engine API. This is an IPC Unix socket, not persistent application data.)*

### How Persistence Works Under the Hood

1. **Named Volumes With `driver_opts` (`o: bind`):** Each volume in `srcs/docker-compose.yml` uses `driver: local` with `type: none`, `o: bind`, and `device: /home/aabouriz/data/<service>`. Docker registers and tracks them as true named volumes (`"Type": "volume"` in `docker inspect`, visible in `docker volume ls`) while storing the underlying files inside `/home/aabouriz/data/`.
2. **Why `Makefile` Runs `mkdir -p` First:** Unlike default Docker volumes in `/var/lib/docker/volumes/`, a `local` volume with `o: bind` requires the target host directory to already exist before `docker compose up` mounts it — otherwise Docker fails to start.
3. **Why WordPress Files Are Downloaded at Runtime (`entrypoint.sh`):** Mounting an empty host-backed directory (`o: bind`) onto `/var/www/html` masks any files baked into the image at build time. Downloading and configuring WordPress inside `wordpress/tools/entrypoint.sh` on first boot populates `/home/aabouriz/data/wordpress` automatically, and subsequent boots skip re-initialization when `wp-config.php` already exists.
4. **Effect of `down` vs `down -v` vs `fclean`:**
   - `make down` (`docker compose down`): Removes containers and `inception_net`. Both Docker volume definitions and host files in `/home/aabouriz/data/` survive.
   - `docker compose down -v`: Removes containers, network, and Docker's named volume metadata — **but does NOT delete the actual files inside `/home/aabouriz/data/`** when `o: bind` is used.
   - `make fclean`: Runs `docker compose down -v --rmi all` **and** `sudo rm -rf /home/aabouriz/data/{mariadb,wordpress,portainer}` to guarantee a completely clean slate for fresh builds.
