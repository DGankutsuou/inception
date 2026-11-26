*This project has been created as part of the 42 curriculum by aabouriz.*

# Inception

## Description

**Inception** is a System Administration and DevOps project focused on building a secure, isolated, multi-container web infrastructure using **Docker** and **Docker Compose** inside a Virtual Machine.

Rather than pulling pre-built application images from Docker Hub, every single service is built from scratch from its own custom `Dockerfile` based on **Debian 12 (`debian:bookworm`)** — the penultimate stable release of Debian — pinned without `:latest` tags for reproducible builds. Each service runs in a dedicated container with its primary daemon running cleanly in the foreground as **PID 1**, communicates exclusively over a private user-defined bridge network, persists data through Docker named volumes mapped to `/home/aabouriz/data`, and protects sensitive credentials with Docker Secrets.

### Infrastructure Overview

The stack combines the complete **Mandatory** WordPress infrastructure and all **5 Bonus** services behind a single hardened **HTTPS (TLSv1.2 / TLSv1.3)** reverse proxy:

```text
                             Internet / Host VM
                                     |
          +--------------------------+--------------------------+
          | HTTPS :443 (TLS 1.2/1.3)                            | FTP :21 & :21100-21110
          v                                                     v
+-------------------+                                 +-------------------+
|       nginx       |  <--- shared volume ----------->|        ftp        |
| (Reverse Proxy &  |      (wordpress_data)           |     (vsftpd)      |
|  TLS Termination) |                                 +-------------------+
+-------------------+
   |   |   |   |
   |   |   |   +--- /portainer/ (HTTP + WebSocket) --> [ portainer :9000 ] --> /var/run/docker.sock
   |   |   |                                                   |
   |   |   +------- /stcalc/    (HTTP) --------------> [  static   :8080 ]   (lighttpd HTML/CSS/JS)
   |   |                                                       |
   |   +----------- /adminer/   (HTTP) --------------> [  adminer  :8080 ]---+
   |                                                                         |
   +--------------- / & *.php   (FastCGI) -----------> [ wordpress :9000 ]   |
                                                          |           |      |
                          +-------------------------------+           |      |
                          | Redis :6379                               | SQL :3306
                          v                                           v      v
                 +-----------------+                         +-------------------+
                 |      redis      |                         |      mariadb      |
                 |  (Object Cache) |                         |    (Database)     |
                 +-----------------+                         +-------------------+
                                                                       |
                                                                (mariadb_data)

  All 8 containers communicate internally on private Docker bridge network: inception_net
  Persistent host data directories: /home/aabouriz/data/{mariadb, wordpress, portainer}
```

### Project Sources & Directory Layout

```text
.
├── Makefile                      # Automates folder setup, build, start, stop, clean, and reset
├── README.md                     # Project overview, design choices, comparisons, and instructions
├── USER_DOC.md                   # End-user & administrator guide (services, access, credentials, checks)
├── DEV_DOC.md                    # Developer setup, operations, debugging, and persistence reference
├── secrets/                      # Local Docker secrets (ignored by Git)
│   ├── db_password.txt
│   ├── db_root_password.txt
│   ├── wp_passwords.txt
│   └── ftp_password.txt
└── srcs/
    ├── .env                      # Non-sensitive environment configuration (ignored by Git)
    ├── docker-compose.yml        # Full multi-container orchestration, volumes, network, and secrets
    └── requirements/
        ├── mariadb/              # MariaDB 10.11 database (Dockerfile + --bootstrap entrypoint)
        ├── wordpress/            # WordPress + PHP-FPM 8.2 + WP-CLI + Redis client extension
        ├── nginx/                # NGINX TLSv1.2/TLSv1.3 server & unified reverse proxy
        └── bonus/
            ├── redis/            # Redis RAM object cache for WordPress (LRU eviction)
            ├── ftp/              # vsftpd passive FTP server mounted to WordPress files
            ├── static/           # Lighttpd static web calculator (pure HTML/CSS/JS, no PHP)
            ├── adminer/          # Lightweight PHP web database manager for MariaDB
            └── portainer/        # Docker container management UI built from official release binary
```

---

## Project Description & Main Design Choices

### Key Architectural Decisions

- **Penultimate Stable Base Image (`debian:bookworm`):** Debian 13 (`trixie`) is the current stable release, making Debian 12 (`bookworm`) the penultimate stable release. Pinning `debian:bookworm` (and tagging all custom images `:v1337` instead of `:latest`) guarantees reproducible builds and prevents breaking package upgrades (such as PHP version shifts).
- **One Service per Container & Proper PID 1:** Every container executes its service directly in the foreground (`nginx -g 'daemon off;'`, `exec php-fpm8.2 -F`, `exec mariadbd --user=mysql`, `redis-server --daemonize no`, `exec vsftpd`, `lighttpd -D`, `php -S`, `/opt/portainer/portainer`) with zero infinite-loop hacks (`tail -f`, `sleep infinity`, `while true`). Using `exec` in shell entrypoints ensures `SIGTERM` reaches the real daemon for graceful shutdowns and prevents database corruption.
- **Offline Database Initialization (`mariadbd --bootstrap`):** Instead of starting a background MariaDB daemon and using fragile `sleep` loops during first boot, MariaDB initializes its database, users, and permissions cleanly in one shot via `--bootstrap` before handing PID 1 to `mariadbd`.
- **Single Hardened Web Entrypoint (Port `443`):** Only **NGINX** exposes port `443` (with `TLSv1.2` and `TLSv1.3` only; HTTP port `80` is disabled). Rather than opening extra host ports for `adminer`, `static`, and `portainer`, NGINX reverse-proxies them under `/adminer/`, `/stcalc/`, and `/portainer/`, giving all web UIs centralized TLS encryption and minimizing the host attack surface. The only additional host ports are `21` and `21100–21110` for passive FTP (as allowed by the Bonus specification).
- **Portainer as the Custom Bonus Service:** Portainer gives administrators a live web dashboard to inspect container health, logs, networks, volumes, and interactive exec shells in one place. To strictly follow the *"no ready-made Docker Hub images"* rule, its `Dockerfile` starts from `debian:bookworm` and downloads the official Portainer Linux release tarball directly from GitHub.

---

### Core Technical Comparisons

#### 1. Virtual Machines vs Docker

| Aspect | Virtual Machines (VMs) | Docker Containers |
| :--- | :--- | :--- |
| **Architecture** | Hypervisor virtualizes physical hardware; every VM runs a full **guest OS + its own kernel**. | Containers run as isolated Linux processes **sharing the host OS kernel** (via namespaces & cgroups). |
| **Startup & Footprint** | Heavy (GBs of disk & RAM); boots in tens of seconds to minutes. | Lightweight (MBs); starts in milliseconds. |
| **Storage Efficiency** | Full OS disk image duplicated per VM. | Immutable **read-only image layers** shared across containers; each container adds only a thin copy-on-write layer. |
| **Isolation & Security** | Stronger isolation boundary (separate kernel per VM). | Process/namespace isolation; a kernel-level vulnerability impacts the shared host kernel. |
| **OS Portability** | Can run any OS (e.g., Windows guest on Linux host). | Must match the host kernel (Linux containers require a Linux kernel). |

#### 2. Secrets vs Environment Variables

| Aspect | Environment Variables (`.env` / `env_file`) | Docker Secrets (`/run/secrets/<name>`) |
| :--- | :--- | :--- |
| **How Data Is Passed** | Injected into the container's process environment (`ENV`). | Mounted read-only as files inside `/run/secrets/` (in-memory `tmpfs` in Docker Swarm; read-only file mount in standalone Compose). |
| **Exposure Risk** | Visible in `docker inspect`, `docker exec <c> env`, `/proc/<pid>/environ`, crash dumps/debug pages (`phpinfo()`), and inherited by **every child process**. | Not present in `docker inspect` or process environment; read explicitly only by the entrypoint/application that opens the secret file. |
| **Use in This Project** | Non-sensitive configuration in `srcs/.env` (`DOMAIN_NAME`, `MYSQL_DATABASE`, `WP_TITLE`, non-secret usernames/emails). | All confidential credentials in `secrets/` (`db_password.txt`, `db_root_password.txt`, `wp_passwords.txt`, `ftp_password.txt`). Both `srcs/.env` and `secrets/` are strictly ignored by Git. |

#### 3. Docker Network vs Host Network

| Aspect | User-Defined Docker Bridge Network (`inception_net`) | Host Network (`network_mode: host`) |
| :--- | :--- | :--- |
| **Network Isolation** | Each container gets its own private network namespace, loopback (`127.0.0.1`), and internal IP. Only ports explicitly published via `ports:` reach the host. | **Zero network isolation** — containers share the host's network stack directly. Every listening port inside any container immediately opens on the host. |
| **Service Discovery** | Built-in **Docker embedded DNS (`127.0.0.11`)** automatically resolves container/service names (`mariadb`, `wordpress`, `redis`, `adminer`, `static`, `portainer`). *(Note: Docker's default `bridge` network `docker0` lacks automatic DNS, which is why a custom bridge is used instead of deprecated `links:`.)* | No automatic container-name DNS; services fight over the same host ports (`8080`, `9000`, etc.) and talk via `127.0.0.1`. |
| **Project Compliance** | Required by the subject (`inception_net`). | Explicitly **forbidden** by the subject. |

#### 4. Docker Volumes vs Bind Mounts

| Aspect | Docker Named Volumes (`driver_opts: o: bind`) | Direct Bind Mounts (`./host/path:/container/path`) |
| :--- | :--- | :--- |
| **Management & Lifecycle** | First-class Docker objects managed by Docker (`docker volume ls`, `docker volume inspect`, `docker compose down -v`). Referenced cleanly by logical name (`wordpress_data`) across multiple containers (`wordpress`, `nginx`, `ftp`). | Completely tied to hardcoded host paths; invisible to `docker volume ls` and outside Docker's volume management API. |
| **Verification (`docker inspect`)** | Reported by Docker Engine as **`"Type": "volume"`**. | Reported by Docker Engine as **`"Type": "bind"`**. |
| **Why `o: bind` Is Used Here** | By default, named volumes store data in `/var/lib/docker/volumes/`. Because the subject requires persistent data to live in **`/home/aabouriz/data/`** while remaining **Docker named volumes**, the `local` volume driver is configured with `driver_opts` (`type: none`, `o: bind`, `device: /home/aabouriz/data/...`). *(Note: `/var/run/docker.sock` on Portainer is an IPC Unix socket for the Docker Engine API, not persistent data storage.)* | Forbidden by the subject for the mandatory WordPress and MariaDB persistent storages. |

---

## Instructions

> For complete step-by-step setup (including `.env` and `secrets/` templates), see [DEV_DOC.md](DEV_DOC.md). For day-to-day usage and verification, see [USER_DOC.md](USER_DOC.md).

### Prerequisites

1. A Linux Virtual Machine with **Docker Engine**, **Docker Compose v2** (`docker compose`), and **GNU Make** installed.
2. Map the local domain in `/etc/hosts`:
   ```bash
   echo "127.0.0.1 aabouriz.42.fr" | sudo tee -a /etc/hosts
   ```
3. Create your local (Git-ignored) configuration and secrets:
   - `srcs/.env` (domain name, database name, non-secret usernames/emails)
   - `secrets/db_password.txt`, `secrets/db_root_password.txt`, `secrets/wp_passwords.txt`, `secrets/ftp_password.txt` (with `chmod 600 secrets/*`)

### Build & Run

From the root of the repository:

```bash
make          # Creates /home/aabouriz/data/* directories, builds all 8 images, and starts the stack
```

### Lifecycle Management

| Command | Action |
| :--- | :--- |
| `make` / `make up` | Create host data directories, build all images, and start all containers in detached mode |
| `make stop` | Stop running containers without removing them |
| `make start` | Start previously stopped containers |
| `make down` | Stop and remove containers and the `inception_net` network (preserves images, volumes, and host data) |
| `make clean` | Run `make down` and remove all unused containers, networks, images, and build cache (`docker system prune -af`; preserves volumes) |
| `make fclean` | Remove containers, network, Docker volume objects, all project images (`down -v --rmi all`), and delete host data under `/home/aabouriz/data/` |
| `make re` | Full wipe (`make fclean`) followed by a clean rebuild and start (`make up`) |

### Access Endpoints

- **WordPress Website:** `https://aabouriz.42.fr/`
- **WordPress Admin Panel:** `https://aabouriz.42.fr/wp-admin`
- **Adminer (Database UI):** `https://aabouriz.42.fr/adminer/`
- **Static Calculator (Lighttpd):** `https://aabouriz.42.fr/stcalc/`
- **Portainer (Docker UI):** `https://aabouriz.42.fr/portainer/`
- **FTP Server (`vsftpd`):** `ftp://127.0.0.1` (port `21`, passive ports `21100–21110`)

---

## Resources

### Official Documentation & Technical References

- **Docker Engine & Dockerfile Best Practices:** https://docs.docker.com/build/building/best-practices/
- **Docker Compose Specification & Secrets:** https://docs.docker.com/compose/how-tos/use-secrets/
- **Docker Networking & Volumes:** https://docs.docker.com/engine/network/ and https://docs.docker.com/engine/storage/volumes/
- **NGINX Documentation (TLS, Reverse Proxy, FastCGI):** https://nginx.org/en/docs/
- **MariaDB Server & `--bootstrap` Reference:** https://mariadb.com/kb/en/documentation/
- **PHP-FPM & WP-CLI Handbook:** https://www.php.net/manual/en/install.fpm.php and https://developer.wordpress.org/cli/commands/
- **Redis Configuration & Eviction Policies:** https://redis.io/docs/latest/operate/oss_and_stack/reference/eviction/
- **vsftpd Manual (`vsftpd.conf`):** https://security.appspot.com/vsftpd/vsftpd_conf.html
- **Lighttpd Documentation:** https://redmine.lighttpd.net/projects/lighttpd/wiki
- **Adminer Documentation:** https://www.adminer.org/
- **Portainer Documentation (Reverse Proxy & Subpath):** https://docs.portainer.io/

### Use of AI

In accordance with the 42 AI Guidelines, AI tools were used strictly as a learning and review assistant — **not** as a blind code generator:
- **Architecture & Code Review:** Auditing custom Dockerfiles, `docker-compose.yml`, NGINX proxy directives, Lighttpd syntax, and shell entrypoint scripts for edge cases (such as TLS versions, permission handling, and idempotency).
- **Conceptual Preparation:** Running mock oral defense Q&A quizzes covering Docker internals, PID 1 signal handling, networking, volumes, FastCGI, Redis caching, passive FTP, and reverse-proxy routing.
- **Documentation Structuring:** Assisting in organizing and proofreading `README.md`, `USER_DOC.md`, and `DEV_DOC.md` to ensure every requirement from the v5.4 subject is clearly and accurately documented.
