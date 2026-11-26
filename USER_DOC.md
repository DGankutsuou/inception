# User & Administrator Documentation (`USER_DOC.md`)

This guide explains, in clear and practical terms, what services run in this **Inception** stack, how to start and stop them, how to access each interface, where credentials live, and how to verify that every service is healthy.

---

## 1. Services Provided by the Stack

All web interfaces are served exclusively over **HTTPS (port `443`, TLSv1.2 / TLSv1.3)** through **NGINX**. Plain HTTP (port `80`) is intentionally disabled.

### Mandatory Services

| Service | Container | Access / Role |
| :--- | :--- | :--- |
| **NGINX** | `nginx` | The single HTTPS entrypoint (`https://aabouriz.42.fr`). Terminates TLS (self-signed certificate), serves static WordPress files, forwards PHP requests to WordPress via FastCGI, and reverse-proxies the bonus web dashboards. |
| **WordPress + PHP-FPM** | `wordpress` | Runs PHP 8.2 (`php-fpm8.2`) and hosts the WordPress website (`https://aabouriz.42.fr/`) and admin panel (`/wp-admin`). Automatically installs WordPress, creates two users (an administrator and a regular author), and enables Redis caching on first boot. |
| **MariaDB** | `mariadb` | Stores all WordPress data (posts, pages, comments, users, and settings). Runs privately inside the internal Docker network on port `3306` with no public host port. |

### Bonus Services

| Service | Container | Access / Role |
| :--- | :--- | :--- |
| **Redis Cache** | `redis` | In-memory (RAM) object cache for WordPress (256 MB cap, `allkeys-lru` eviction). Caches database query results so WordPress does not hit MariaDB on disk for repeated reads. Private to the internal network on port `6379`. |
| **FTP Server (`vsftpd`)** | `ftp` | Provides direct FTP access (`ftp://127.0.0.1`, port `21`, passive ports `21100–21110`) directly into the WordPress website volume (`/var/www/html`) so administrators can upload or edit site files. |
| **Static Website (`lighttpd`)** | `static` | Serves a standalone, pure HTML/CSS/JavaScript calculator (zero PHP) at `https://aabouriz.42.fr/stcalc/`. |
| **Adminer** | `adminer` | Lightweight web database interface at `https://aabouriz.42.fr/adminer/` for browsing tables, running SQL queries, and inspecting MariaDB visually. |
| **Portainer** | `portainer` | Web-based Docker management dashboard at `https://aabouriz.42.fr/portainer/` for monitoring containers, reading live logs, inspecting volumes/networks, and opening interactive container consoles. |

---

## 2. Starting and Stopping the Project

Run all commands from the root directory of the repository:

| Goal | Command | What Happens to Your Data? |
| :--- | :--- | :--- |
| **Build & Start Everything** | `make` (or `make up`) | Creates `/home/aabouriz/data/*`, builds all images, and starts all 8 containers in the background. |
| **Pause Services** | `make stop` | Stops running containers cleanly. Containers, images, and **all data are preserved**. |
| **Resume Services** | `make start` | Restarts previously stopped containers with **all data intact**. |
| **Stop & Remove Containers** | `make down` | Stops and removes containers and the Docker network. **Images, volumes, and all WordPress/DB/Portainer data are preserved** (use `make down && make up` to verify persistence!). |
| **Clean Unused Docker Cache** | `make clean` | Runs `make down` + `docker system prune -af` (deletes unused images/cache, **keeps volumes and host data**). |
| **Complete Factory Reset** | `make fclean` | **WARNING:** Removes containers, network, images, Docker volumes, **AND deletes all persistent data** in `/home/aabouriz/data/`. |
| **Reset & Rebuild From Scratch** | `make re` | Runs `make fclean` followed by `make up` for a clean first-boot installation. |

---

## 3. Accessing the Website & Administration Panels

> **Note on Browser SSL Warning:** Because this project runs locally on `aabouriz.42.fr` with a **self-signed TLS certificate** (not signed by a public Certificate Authority like Let's Encrypt), your browser displays a security warning on first visit. Click **Advanced -> Accept the Risk / Proceed**. Once accepted, all traffic is fully encrypted with TLSv1.2 or TLSv1.3.

### WordPress Public Website & Admin Dashboard
- **Website:** Open `https://aabouriz.42.fr/`
- **Admin Panel:** Open `https://aabouriz.42.fr/wp-admin`
  - Sign in with the administrator username from `srcs/.env` (`WP_ADMIN_USER`, e.g., `aabouriz`) and the password `WP_ADMIN_PASSWORD` stored in `secrets/wp_passwords.txt`.
  - A second non-administrator account (`WP_USER`, role `author`, password `WP_USER_PASSWORD`) can also log in to publish posts or leave comments.

### Adminer (Database Administration)
- **URL:** `https://aabouriz.42.fr/adminer/`
- **Login Form Values:**
  - **System:** `MySQL`
  - **Server:** `mariadb` *(use the Docker service name, **not** `localhost`)*
  - **Username:** value of `MYSQL_USER` in `srcs/.env` (e.g., `aabouriz`) *(do **not** use `root`, which is intentionally restricted to `localhost` inside the MariaDB container for security)*
  - **Password:** contents of `secrets/db_password.txt`
  - **Database:** value of `MYSQL_DATABASE` in `srcs/.env` (`wordpress`)

### Static Website (Calculator)
- **URL:** `https://aabouriz.42.fr/stcalc/`
- Works immediately in the browser with mouse or keyboard (`0-9`, `+ - * /`, `Enter`, `Backspace`, `Escape`).

### Portainer (Container Dashboard)
- **URL:** `https://aabouriz.42.fr/portainer/`
- **First-Time Setup:** On a fresh installation (`make fclean && make up`), Portainer opens an initial admin account creation screen for **5 minutes**. Create your admin username and password (at least 12 characters), then select **Get Started** to manage the local Docker environment.
- **If You See a 5-Minute Timeout Message:** For security, Portainer locks the initial setup page if nobody creates an admin user within 5 minutes of a fresh boot. Simply reset the 5-minute window with:
  ```bash
  docker restart portainer
  ```
  Then refresh `https://aabouriz.42.fr/portainer/`.

### FTP Access to WordPress Files
- **Host:** `127.0.0.1` (or `aabouriz.42.fr`), **Port:** `21` (Passive mode enabled on ports `21100–21110`)
- **Username:** value of `FTP_USER` in `srcs/.env` (e.g., `ftpuser`)
- **Password:** contents of `secrets/ftp_password.txt`
- **Option A — Graphical File Manager / FileZilla:** Connect to `ftp://127.0.0.1` with the credentials above. You are jailed (`chroot`) directly inside `/var/www/html`.
- **Option B — Command Line (Quick Upload Test):**
  ```bash
  echo "FTP upload works!" > test_ftp.txt
  curl -T test_ftp.txt ftp://127.0.0.1/ --user ftpuser:$(cat secrets/ftp_password.txt)
  curl -k https://aabouriz.42.fr/test_ftp.txt
  ```

---

## 4. Locating and Managing Credentials

All configuration and credentials are stored **locally only** and excluded from Git via `.gitignore`:

| File | Contains | Notes |
| :--- | :--- | :--- |
| `srcs/.env` | Non-sensitive settings: `DOMAIN_NAME`, `MYSQL_DATABASE`, `MYSQL_USER`, `WP_TITLE`, `WP_ADMIN_USER`, `WP_ADMIN_EMAIL`, `WP_USER`, `WP_USER_EMAIL`, `FTP_USER` | Plain `KEY=VALUE` format. |
| `secrets/db_password.txt` | MariaDB password for `MYSQL_USER` | Single raw password string (no extra spaces). Mounted at `/run/secrets/db_password`. |
| `secrets/db_root_password.txt` | MariaDB `root@localhost` password | Single raw password string. Mounted at `/run/secrets/db_root_password`. |
| `secrets/wp_passwords.txt` | `WP_ADMIN_PASSWORD=...` and `WP_USER_PASSWORD=...` | Sourced by the WordPress entrypoint from `/run/secrets/wp_passwords`. |
| `secrets/ftp_password.txt` | Password for `FTP_USER` | Single raw password string. Mounted at `/run/secrets/ftp_password`. |

### Managing Passwords & WordPress Users
- **Keep secret files private:** Ensure secret files are readable only by your user (`chmod 600 secrets/*`).
- **Changing WordPress passwords or roles without wiping data:**
  - Use the WordPress Admin Dashboard (**Users -> All Users**), or run WP-CLI directly:
    ```bash
    # List all WordPress users and roles
    docker exec wordpress wp user list --allow-root

    # Change a user's role (example: author -> editor)
    docker exec wordpress wp user set-role usernormal editor --allow-root

    # Update a user's password
    docker exec wordpress wp user update usernormal --user_pass='NewStrongPass!' --allow-root
    ```
- **Changing database or initial setup passwords completely:** Update the corresponding file in `secrets/` and perform a clean rebuild (`make fclean && make up`), since first-boot credentials are written to MariaDB and `wp-config.php` only during initialization.

---

## 5. Checking That All Services Are Running Correctly

Use this checklist to confirm the entire stack is healthy:

### 1. All 8 Containers Are Up & Only Expected Ports Are Open
```bash
docker compose -f srcs/docker-compose.yml ps
```
Expected state: all 8 containers (`mariadb`, `wordpress`, `nginx`, `redis`, `ftp`, `adminer`, `static`, `portainer`) are **`Up`**. Only `nginx` publishes `443->443`, and `ftp` publishes `21->21` + `21100-21110`.

### 2. HTTPS Works, TLSv1.0/1.1 Are Rejected, and Port 80 Is Closed
```bash
# Port 80 (HTTP) must refuse connection
curl -I http://aabouriz.42.fr

# TLSv1.1 and older must fail handshake
curl -kIv --tls-max 1.1 https://aabouriz.42.fr

# TLSv1.2 and TLSv1.3 must succeed (HTTP 200)
curl -kIv --tlsv1.2 --tls-max 1.2 https://aabouriz.42.fr
curl -kIv --tlsv1.3 https://aabouriz.42.fr
```

### 3. WordPress Users & MariaDB Data Exist
```bash
# Verify the two WordPress users exist
docker exec wordpress wp user list --allow-root

# Inspect MariaDB tables and posts directly
docker exec -it mariadb mariadb -u aabouriz -p wordpress -e "SHOW TABLES; SELECT ID, post_title, post_status FROM wp_posts WHERE post_type='post';"
```

### 4. Redis Object Cache Is Actively Serving WordPress
```bash
# Check WordPress <-> Redis connection status
docker exec wordpress wp redis status --allow-root

# Watch live cache commands in real time (run this, then refresh https://aabouriz.42.fr in your browser)
docker exec redis redis-cli monitor

# Check cache hit/miss counters
docker exec redis redis-cli info stats | grep keyspace
```

### 5. Bonus Web Endpoints Respond Over HTTPS
```bash
curl -kI https://aabouriz.42.fr/stcalc/
curl -kI https://aabouriz.42.fr/adminer/
curl -kI https://aabouriz.42.fr/portainer/
```

### 6. Data Persistence Across Container Recreation
1. Create a new post or comment on `https://aabouriz.42.fr/`.
2. Run `make down && make up` (destroys and recreates all containers and the network).
3. Reload `https://aabouriz.42.fr/` — your post/comment and all accounts remain intact.
