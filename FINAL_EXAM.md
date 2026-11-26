# INCEPTION — THE ULTIMATE FINAL DEFENSE EXAM

> **Candidate:** `aabouriz`  
> **Scope:** Full 42 Inception Defense Simulation (Strict Docker Core + Mandatory Stack + Bonus Stack)  
> **Total Questions:** 65 (45 Mandatory + 20 Bonus)  
> **Reminder:** **DELETE THIS FILE** (and `inception_subject.pdf`) before your final `git push`!

---

## Exam Rules & Grading Protocol

1. **How to answer:** Write your answers directly below each `**Answer:**` marker in this file, save it, and tell me to grade it.
2. **The `EASY` Rule:** If you are 100% certain you know a question cold and don't want to waste time typing a long answer, write `EASY`. I will count it as **CORRECT (full credit)** — **you take full responsibility** for owning that topic during the real defense. *(Warning: read carefully before writing `EASY` — several questions contain subtle traps!)*
3. **Pass / Mini-Exam Decision:**
   - **Part I — Strict Docker Core (Q1–Q25):** Must score **>= 85%** with no fatal conceptual errors.
   - **Part II — Mandatory Stack & Subject (Q26–Q45):** Must score **>= 85%**.
   - **Part III — Bonus Stack (Q46–Q65):** Must score **>= 80%** *(only counts if Parts I & II both pass, just like the real 42 evaluation)*.
   - **Pass all gates** -> **GREEN LIGHT: READY TO PUSH.**
   - **Miss a gate or show weak spots** -> **MINI-EXAM REQUIRED** targeting only your weak areas.
4. **No fluff needed:** Crisp, precise, technically accurate answers beat long essays.

---

# PART I — STRICT DOCKER CORE (Mandatory Gate)

> *Covers Containers vs VMs, Dockerfiles, Images & Layers, PID 1 & Signals, Volumes, Networking, Docker Compose, Secrets/Env, and Practical CLI.*

---

### Section 1A — Containers, Images & Virtualization

#### Q1 `[Theory]` (2 pts)
Why is a Docker container much lighter and faster to start than a Virtual Machine? What specific component do containers share with the host that VMs do not — and what is the direct consequence of this for security isolation and running Windows containers on a Linux host?

**Answer:**
a container is sharing the host's kernel so it does not boot, VM's are virtual hardware that run their own kernel and OS.
VM is more secure than a container, VM is fully isolated with its kernel though it shares hardware, but it still safer than sharing kernel.
because the container shares the host's kernel, a windows container needs a windows kernel.

---

#### Q2 `[Trap]` (2 pts)
True or False — and justify your answer:
> *"A Docker image is a single frozen binary snapshot, and when you run 5 containers from the same 150 MB image, Docker copies that 150 MB 5 times on disk (750 MB total)."*

**Answer:**
false, an image is a compound of read only layers, and it is stored as a json meta data, and when ever I run a container from it all the containers
share the same RO layers, but each has it own top RW layer.

---

#### Q3 `[Theory]` (2 pts)
Why does the Inception subject forbid `:latest` tags (both in `FROM` and in `image:`) and require the penultimate stable version of Debian/Alpine? What concrete problem happens in production or during an evaluation 6 months later if you use `FROM debian:latest`?

**Answer:**
debian:latest of today is not guaranteed to be the same latest as even the next hour! latest means last version
meaning if they changed the version I may incounter errors, the behaiviour of some commands may not stay the same,
they told me to use the penultimate stable because this version won't recieve updatesof which may cause problems. 

---

### Section 1B — Dockerfile Craft, Layers & Caching

#### Q4 `[Trap]` (2 pts)
Look at these two Dockerfile snippets:

```dockerfile
# Snippet A
RUN apt-get update
RUN apt-get install -y nginx
RUN rm -rf /var/lib/apt/lists/*
```

```dockerfile
# Snippet B
RUN apt-get update && apt-get install -y --no-install-recommends nginx \
    && rm -rf /var/lib/apt/lists/*
```

Give **TWO distinct technical problems** with Snippet A that Snippet B solves.

**Answer:**
1 -> running apt-get install alone makes its impact get painted in a layer for ever, RUN rm -rf /var/lib/apt/lists/* won't delete what was painted in the previous image!

2 -> RUN apt-get install -y nginx without --no-install-recommends fills the image with some unneeded packages apt-get installed just as a recommendation

---

#### Q5 `[Trap]` (2 pts)
Suppose you have a Dockerfile:
```dockerfile
FROM debian:bookworm
ENTRYPOINT ["nginx"]
CMD ["-g", "daemon off;"]
```
What exact command gets executed in each of these three cases?
1. `docker run nginx:v1337`
2. `docker run nginx:v1337 -t`
3. `docker run --entrypoint /bin/bash nginx:v1337`

Now suppose instead the Dockerfile only had `CMD ["nginx", "-g", "daemon off;"]` (no `ENTRYPOINT`). What happens in case 2 (`docker run nginx:v1337 -t`)?

**Answer:**
1: nginx -g daemon off;
2: nginx -t
3: /bin/bash
last in case 2: will run -t inside the container causing command not found

---

#### Q6 `[Trap]` (2 pts)
Compare these two lines in a Dockerfile:
- Form A: `ENTRYPOINT /usr/local/bin/entrypoint.sh`
- Form B: `ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]`

What is the critical difference at runtime regarding PID 1, signals (`SIGTERM`), and `CMD` arguments?

**Answer:**
A: will make /bin/bash PID1 to run /usr/local/bin/entrypoint.sh through it. SIGTERM won't reach the entrypoint.sh it will reach bash
B: "/usr/local/bin/entrypoint.sh" is the PID 1 and SIGTERM will reach it straight!
the CMD arguments
Form A is /bin/bash -c /usr/local/bin/entrypoint.sh CMD. here the CMD will not do anything at all
Form B: is /usr/local/bin/entrypoint.sh CMD. the CMD is added on our executable so it has the impact we desire

---

#### Q7 `[Theory]` (2 pts)
Explain the exact difference between `ARG` and `ENV` in a Dockerfile:
1. When is each available (build time vs runtime)?
2. Why is `ARG` (even though it's "build-time only") STILL a **terrible** place to pass a database password? How could an evaluator recover a secret passed via `ARG` from the built image?

**Answer:**
ARG is build time: it creates variables inside the Dockerfile it self. and we can see them through -> docker image history imagename
ENV is both: it creates envirenment variables that will get stored in th image metadata it will not create extra layer,
I can see them also through -> docker image history imagename , or through -> docker image inspect imagename
or even from the running container docker exec containername env.

---

#### Q8 `[Theory]` (2 pts)
What is the difference between `COPY` and `ADD` in a Dockerfile, and why do Docker best practices say to prefer `COPY` unless you specifically need `ADD`'s extra behavior? Also: what does `.dockerignore` actually do during `docker build` (and why does it matter for both build speed and security)?

**Answer:**
I never used ADD to know the difference, .dockerignore used when we COPY . target, .dockerignore makes us ignore the things we do not want to copy.
we must ignore .env and secrets/ for security and we ingnore things like .git to improve speed build, we do not copy something large we do not even need

---

#### Q9 `[Practical]` (2 pts)
In a Dockerfile, why should `COPY tools/entrypoint.sh ...` come **after** `RUN apt-get update && apt-get install ...` instead of before it? What happens to build times during development if you swap their order?

**Answer:**
the buildres rebuild from the changed layer down. meaning everytime I change is the entry.sh update and install will be executed again and again wasting time and resources.

---

### Section 1C — PID 1, Daemons, Signals & Restarts

#### Q10 `[Theory — Crucial]` (3 pts)
Your `mariadb/tools/entrypoint.sh` ends with:
```bash
exec mariadbd --user=mysql
```
1. What happens if you remove the word `exec` (so it's just `mariadbd --user=mysql`)? Who is PID 1?
2. What happens when someone runs `docker stop mariadb` **with `exec`** vs **without `exec`**? Be specific about `SIGTERM`, the 10-second grace period, `SIGKILL`, and database corruption risk!

**Answer:**
1: without exec bash will call fork for mariadb and keep it self pid 1
2: bash will recieve the signale since it is pid 1, but bash ignores it, docker wait 10 seconds and kills pid 1 (bash).
the kernel kills all processes in a namespace that its pid1 got killed. mariadb will not exit gracefully so data might be lost

---

#### Q11 `[Theory]` (2 pts)
Why does the subject explicitly ban starting containers with `tail -f`, `sleep infinity`, `while true`, or `bash` while running the actual service in the background (`service nginx start && tail -f /dev/null`)? Name **three** concrete things that break when you do that.

**Answer:**
1: restart on-failure will not work sence pid 1 (while true) runs happilly
2: my service will not recieve SEGTERM causing it to get killed after 10s
3: `tail -f`, `sleep infinity`, `while true` these are useless processes running
if our service crashed we cannot even know! the stupid `sleep infinity` still runing the container is up


---

#### Q12 `[Trap]` (3 pts)
Compare these three Docker Compose restart policies:
- `restart: on-failure`
- `restart: unless-stopped`
- `restart: always`

Now answer these 3 tricky scenarios for **`restart: on-failure`**:
1. Evaluator runs `docker kill nginx` (`SIGKILL`). Does it restart? Why?
2. Evaluator runs `docker exec nginx nginx -s stop` (or `docker exec nginx kill 1`, sending `SIGTERM` so Nginx exits cleanly with code `0`). Does it restart? Why?
3. Evaluator reboots the VM after all containers were running cleanly. Does `on-failure` restart them on boot? What about `unless-stopped` and `always`?

**Answer:**
on-failure: only if the exit status is not 0 and the container is not stopped.
unless-stopped: EASY look at its name
always: the name does not mean even-if-stopped. but with always the container will restart after reboot, while the others will not restart it after a reboot

1: no. docker kill is like docker stop it just not give the 10s waiting. acually it is what is sent after 10s of waiting from docker stop
2: if nginx exited with 0 through these tests it will not restart at all
3: only always will restart them

---

### Section 1D — Volumes & Persistent Storage

#### Q13 `[Theory — #1 Evaluation Trap]` (3 pts)
Your `docker-compose.yml` defines:
```yaml
volumes:
  mariadb_data:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/aabouriz/data/mariadb
```
An evaluator looks at `o: bind` and says: *"Hey! That says `o: bind` — you're using a bind mount, and the subject forbids bind mounts! You fail!"*
How do you prove them wrong, both **conceptually** and with a **Docker CLI command** (`docker inspect` / `docker volume ls`)? What is the actual difference between a Docker named volume configured with `driver_opts` (`o: bind`) vs a direct bind mount (`- /home/aabouriz/data/mariadb:/var/lib/mysql`)?

**Answer:**
the subject forbids direct bind mounts, what I am doing here it a named volume that is bound to path in my host, a volume is bound in a default directory made by Docker, but the subject says that wemust bind our named volumes into /home/aabouriz/data/ ; by doing so; our named volume will refere to our spicified device that we can access and control. a direct bind mount will make the path /home/aabouriz/data/mariadb out of docker control! you can't control it via docker nor inspect it. (I think there are more differences but I f)

---

#### Q14 `[Trap]` (2 pts)
Suppose a Docker image already has files inside `/var/www/html` baked into the image at build time.
1. What happens when you mount an **empty standard Docker named volume** (no `driver_opts`) onto `/var/www/html`?
2. What happens when you mount a **host bind mount** (or a named volume with `driver_opts: o: bind`) pointing to an empty host directory `/home/aabouriz/data/wordpress` onto `/var/www/html`?
3. What happens if `/home/aabouriz/data/mariadb` does **NOT** exist yet on the host when you run `docker compose up` with your `driver_opts` volume?

**Answer:**


---

#### Q15 `[Practical]` (2 pts)
What happens to your containers, network, images, Docker named volumes, and the actual files inside `/home/aabouriz/data/mariadb` after EACH of these commands?
1. `docker compose stop`
2. `docker compose down`
3. `docker compose down -v`
4. `docker system prune -af`

*(Watch out for #3 with `driver_opts: o: bind` — think VERY carefully!)*

**Answer:**


---

### Section 1E — Docker Networking & Ports

#### Q16 `[Theory]` (2 pts)
Why does the subject forbid `network_mode: host` and `links:`? Compare:
1. Custom user-defined `bridge` network (like `inception_net`)
2. Default `bridge` network (`docker0`)
3. `host` network

Specifically: why can `wordpress` reach MariaDB using the hostname `mariadb` on `inception_net`, whereas on Docker's default `bridge` network that hostname lookup fails?

**Answer:**


---

#### Q17 `[Trap]` (2 pts)
In your `mariadb/Dockerfile`, you wrote `EXPOSE 3306`.
1. If you DELETE `EXPOSE 3306` from `mariadb/Dockerfile`, can `wordpress` still connect to `mariadb:3306`?
2. If you KEEP `EXPOSE 3306` (and do NOT add `ports:` in `docker-compose.yml`), can you run `mariadb -h 127.0.0.1 -P 3306` from the host VM to connect to MariaDB?
3. So what is the ACTUAL difference between `EXPOSE` in a Dockerfile and `ports:` in `docker-compose.yml`?

**Answer:**


---

#### Q18 `[Trap]` (2 pts)
A student configures WordPress with `DB_HOST=127.0.0.1:3306` (or `localhost:3306`) and Nginx with `fastcgi_pass 127.0.0.1:9000;`, reasoning: *"All my containers run on the same VM, so localhost is the same machine!"*
Why does this completely fail, and what does `127.0.0.1` actually refer to inside a container?

**Answer:**


---

### Section 1F — Docker Compose, Secrets & Env

#### Q19 `[Theory]` (3 pts)
Compare **Docker Secrets** vs **Environment Variables (`.env` / `env_file`)**:
1. Inside a running container, where do Docker Secrets appear, and how are they mounted (what filesystem / permissions concept)?
2. Give **two concrete ways** a password stored in an environment variable can leak that a Docker Secret avoids.
3. Why does the subject still require `.env` even when you use Docker Secrets? What belongs in `.env` vs `secrets/`?

**Answer:**


---

#### Q20 `[Trap]` (2 pts)
In `docker-compose.yml`:
```yaml
wordpress:
  depends_on:
    - mariadb
```
1. Does `depends_on: [mariadb]` guarantee that MariaDB is **ready to accept SQL connections** before `wordpress` starts? Why or why not?
2. How do you make Docker Compose actually wait until MariaDB is accepting connections before starting `wordpress`? Write the exact Compose YAML keys needed.

**Answer:**


---

#### Q21 `[Trap]` (2 pts)
Explain the exact difference between:
- `docker compose restart wordpress`
- `docker compose up -d wordpress`
- `docker compose up -d --build wordpress`

Specifically: If you edit `srcs/.env` or `srcs/requirements/nginx/conf/nginx.conf`, which of those three commands will apply the change, and which ones will silently keep using the OLD config/env?

**Answer:**


---

### Section 1G — Practical Docker CLI & Debugging

#### Q22 `[Practical]` (2 pts)
Write the exact Docker commands an evaluator (or you during debugging) would use to check ALL of the following:
1. Verify what process is running as **PID 1** inside the `mariadb` container.
2. Verify all containers are attached to `inception_net` and see their internal IPs.
3. Inspect the `wordpress_data` volume to prove its driver options point to `/home/aabouriz/data/wordpress`.
4. List only the published host ports across all running containers.

**Answer:**


---

#### Q23 `[Practical / Debug]` (2 pts)
A container is stuck in a crash loop (`Restarting (1) 3 seconds ago`), so `docker exec -it <container> bash` fails with `Error response from daemon: Container ... is restarting, wait until the container is running`.
Give **two practical ways** to find out WHY it's crashing and inspect its filesystem/environment interactively.

**Answer:**


---

#### Q24 `[Trap]` (2 pts)
Look at `docker-compose.yml` line 1:
Notice you did NOT put `version: "3.8"` at the top of `srcs/docker-compose.yml`, and your `Makefile` calls `docker compose` (with a space) instead of `docker-compose` (with a hyphen).
1. Why is omitting `version:` actually **modern best practice**?
2. What is the difference between `docker-compose` (v1) and `docker compose` (v2)?

**Answer:**


---

#### Q25 `[Practical]` (2 pts)
In your `Makefile`, you have:
```makefile
clean: down
	docker system prune -af
```
If you run `make clean` while all your containers are stopped, what gets deleted and what survives? Why might running `docker system prune -af` right before a defense (on a slow network) hurt you?

**Answer:**


---

# PART II — MANDATORY STACK, SUBJECT & LIVE DEFENSE (Mandatory Gate)

> *Covers NGINX + TLS, WordPress + PHP-FPM, MariaDB, End-to-End Request Flow, Troubleshooting, Subject Compliance, and Live Modification Drills.*

---

### Section 2A — NGINX & TLS

#### Q26 `[Theory]` (2 pts)
How does `https://aabouriz.42.fr` resolve to your VM's Nginx container without buying a real domain name? What file on the host controls this, and what happens if you forget to configure it?

**Answer:**


---

#### Q27 `[Theory / Security]` (2 pts)
1. Why does the browser show a big red *"Warning: Potential Security Risk Ahead"* when visiting `https://aabouriz.42.fr`?
2. After you accept the warning, is the traffic between your browser and Nginx **encrypted** or **plaintext**? What is the actual difference between a self-signed certificate and a CA-signed certificate (like Let's Encrypt)?

**Answer:**


---

#### Q28 `[Practical]` (2 pts)
Write the exact CLI command(s) (using `curl` or `openssl s_client`) you would run during defense to prove to an evaluator ALL THREE of these:
1. Port `80` (HTTP) is closed / refused.
2. TLSv1.0 and TLSv1.1 connections to port `443` are **rejected**.
3. TLSv1.3 (or TLSv1.2) connection to `https://aabouriz.42.fr` succeeds.

**Answer:**


---

#### Q29 `[Trap — Own Code]` (3 pts)
Look at your `nginx.conf`:
```nginx
root /var/www/html;
index index.php index.html;

location / {
    try_files $uri $uri/ /index.php?$args;
}

location ~ \.php$ {
    include snippets/fastcgi-php.conf;
    fastcgi_pass wordpress:9000;
}
```
1. Why does **NGINX** need the `wordpress_data:/var/www/html` volume mounted at all if PHP runs inside the `wordpress` container? Give **TWO** reasons!
2. What happens if NGINX mounts `wordpress_data` at `/var/www/wordpress` while the `wordpress` container mounts it at `/var/www/html`? Why does `fastcgi_pass` fail with `File not found.`?
3. What does `try_files $uri $uri/ /index.php?$args;` actually do when a user visits a WordPress permalink like `https://aabouriz.42.fr/2026/11/hello-world/`?

**Answer:**


---

#### Q30 `[Theory]` (2 pts)
Explain the difference between `proxy_pass` (HTTP reverse proxy, used for Adminer/Static/Portainer) and `fastcgi_pass` (FastCGI protocol, used for WordPress). Why can't you just use `proxy_pass http://wordpress:9000;`?

**Answer:**


---

#### Q31 `[Trap]` (2 pts)
In `nginx/Dockerfile`, you run:
```dockerfile
COPY conf/nginx.conf /etc/nginx/sites-available/default
```
Wait — why didn't you have to create a symlink in `/etc/nginx/sites-enabled/` or delete an old default port-80 site? Where in Debian's `/etc/nginx/nginx.conf` does `/etc/nginx/sites-available/default` actually get loaded?

**Answer:**


---

### Section 2B — WordPress & PHP-FPM

#### Q32 `[Theory]` (2 pts)
1. What is PHP-FPM, and why do we run it in a separate container from Nginx instead of installing `mod_php` or Nginx inside the WordPress container?
2. In `wordpress/Dockerfile`, you ran:
   ```dockerfile
   sed -i "s|listen = /run/php/php8.2-fpm.sock|listen = 9000|g" /etc/php/8.2/fpm/pool.d/www.conf
   ```
   Why did you have to replace the Unix socket with TCP port `9000`? And what does the `-F` flag in `exec php-fpm8.2 -F` do?

**Answer:**


---

#### Q33 `[Trap — Own Code]` (3 pts)
Trace what happens in your `wordpress/tools/entrypoint.sh` if, on a very slow first boot, MariaDB takes **35 seconds** to initialize:
1. What does your `for i in $(seq 1 30)` loop do at second 30?
2. What happens at `wp config create` vs `wp core install`?
3. When Docker restarts the `wordpress` container 2 seconds later (now MariaDB IS ready!), what happens at `if [ ! -f "/var/www/html/wp-config.php" ]` — and what does the evaluator see when they open `https://aabouriz.42.fr`?

**Answer:**


---

#### Q34 `[Theory]` (2 pts)
In `wordpress/tools/entrypoint.sh`, you pass `--allow-root` to every `wp` command, and then at the end you run `chown -R www-data:www-data /var/www/html`.
1. Why does WP-CLI refuse to run without `--allow-root` inside your entrypoint?
2. Why is `chown -R www-data:www-data /var/www/html` necessary BEFORE `exec php-fpm8.2 -F`? What specifically breaks inside the WordPress admin panel if `/var/www/html` stays owned by `root:root`?

**Answer:**


---

#### Q35 `[Subject Check]` (2 pts)
What are ALL the subject requirements regarding WordPress users?
1. How many users must exist in the database, and what roles?
2. Give 4 examples of FORBIDDEN administrator usernames (including sneaky edge cases).
3. Write the exact command (either via `wp-cli` inside `wordpress` OR via SQL inside `mariadb`) to prove to the evaluator that both users exist in the database.

**Answer:**


---

### Section 2C — MariaDB

#### Q36 `[Theory]` (2 pts)
In `mariadb/Dockerfile`, you ran:
```dockerfile
sed -i "s/127.0.0.1/0.0.0.0/g" /etc/mysql/mariadb.conf.d/50-server.cnf
```
1. What directive in `50-server.cnf` does this modify, and what error does WordPress get if you forget it?
2. Does binding to `0.0.0.0` inside the MariaDB container expose MariaDB to the public internet or even to the host VM? Explain why or why not.

**Answer:**


---

#### Q37 `[Theory — Own Code]` (3 pts)
Look at your `mariadb/tools/entrypoint.sh`:
```sql
CREATE DATABASE IF NOT EXISTS `${MYSQL_DATABASE}`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON `${MYSQL_DATABASE}`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
```
1. Why did you write `'${MYSQL_USER}'@'%'` instead of `'${MYSQL_USER}'@'localhost'`?
2. Why did you keep `'root'@'localhost'` instead of `'root'@'%'`?
3. Why did you use `mariadbd --user=mysql --bootstrap < /tmp/init.sql` instead of starting `service mariadb start`, running `mariadb < /tmp/init.sql`, and stopping it? What does `--bootstrap` do?

**Answer:**


---

#### Q38 `[Practical]` (2 pts)
During evaluation, the evaluator creates a new blog post or comment on your WordPress site, then asks you:
*"Prove to me from the terminal inside MariaDB that this new comment/post is actually stored in the database, and prove it survives destroying and recreating the containers."*
1. Write the exact shell + SQL commands to log into MariaDB and display the WordPress tables and recent posts/comments.
2. Which Makefile target (`make down && make up` vs `make fclean && make up`) should you run to prove persistence without wiping the data — and what happens if you run the wrong one?

**Answer:**


---

### Section 2D — End-to-End Flow, Debugging & Live Modification Drills

#### Q39 `[Theory — Big Picture]` (3 pts)
Trace the complete journey of a single browser request to `https://aabouriz.42.fr/` (assuming WordPress is installed and Redis is disabled for a moment). Name every hop, protocol, hostname/IP resolution, and port number from the browser all the way to the database and back.

**Answer:**


---

#### Q40 `[Debug Scenario]` (3 pts)
Match each symptom to its **most likely root cause** in an Inception stack, and state the **first command** you would run to confirm it:
1. Browser shows **`502 Bad Gateway`** (Nginx error page) on `https://aabouriz.42.fr/`.
2. Browser shows plain text **`File not found.`** (white page, 404) on `https://aabouriz.42.fr/`.
3. Browser shows **`Error establishing a database connection`** (WordPress error page).
4. Browser shows **`ERR_CONNECTION_REFUSED`** immediately.

**Answer:**


---

#### Q41 `[Trap / Debug]` (2 pts)
While all containers are running, you recreate ONLY the `wordpress` container (`docker compose up -d --force-recreate wordpress`), and Docker assigns the new `wordpress` container a different IP inside `inception_net` (e.g., `172.18.0.9` instead of `172.18.0.4`). Suddenly `https://aabouriz.42.fr/` returns `502 Bad Gateway` even though `wordpress` is healthy and listening on port `9000`!
**Why did this happen in Nginx**, and how do you fix it (both quick runtime fix and permanent `nginx.conf` fix)?

**Answer:**


---

#### Q42 `[Defense Live-Modification Drill — Chapter IX]` (2 pts)
Remember Chapter IX of the subject: evaluators can ask for a brief live modification!
Suppose the evaluator says:
*"Add a custom HTTP response header `X-Inception-Student: aabouriz` to all responses from Nginx, apply it cleanly, and prove with `curl` that the header appears."*
Give the exact edit + exact command(s) to rebuild/reload + exact `curl` command to verify it.

**Answer:**


---

#### Q43 `[Defense Live-Modification Drill — Chapter IX]` (2 pts)
Suppose the evaluator says:
*"Change your WordPress non-admin user's role from `author` to `editor` right now without wiping the database, and prove it took effect."*
How do you do this in 1 command from the host terminal using Docker + WP-CLI?

**Answer:**


---

#### Q44 `[Subject Compliance]` (2 pts)
Check your repository right now against the v5.4 subject (`inception_subject.pdf`):
1. Which **3 Markdown documentation files** MUST exist at the root of your repo, and what **exact italicized first line** + **4 comparison topics** are mandatory in `README.md`?
2. If you accidentally committed `secrets/db_password.txt` in commit #3, then deleted it in commit #4 and added `secrets/` to `.gitignore`, are you safe from the *"credentials found in your Git repository will result in project failure"* rule? Why or why not?

**Answer:**


---

#### Q45 `[Trap — Subject & Security]` (2 pts)
In `mariadb/tools/entrypoint.sh`, you wrote:
```bash
#!/bin/bash
set -e

[ -f "/run/secrets/db_password" ] && MYSQL_PASSWORD=$(cat /run/secrets/db_password)
```
Suppose someone clones your repo and forgets to create `secrets/db_password.txt` (or misnames the secret mount so `/run/secrets/db_password` does not exist).
Will `set -e` abort the script on that line? **YES or NO — and WHY?** What actually happens next?

**Answer:**


---

# PART III — BONUS STACK (Bonus Gate)

> *Covers Redis Cache, FTP (vsftpd), Static Website (lighttpd), Adminer, and Portainer.*

---

### Section 3A — Redis Cache

#### Q46 `[Theory]` (2 pts)
What exact kind of caching does Redis provide for WordPress here? How is **WordPress Object Caching (Redis)** fundamentally different from **HTTP Page Caching (e.g., Nginx FastCGI cache)** or **Browser Caching**? Give a concrete example of what gets stored in Redis.

**Answer:**


---

#### Q47 `[Theory — Own Code]` (2 pts)
In your setup, **3 distinct pieces** work together so WordPress actually uses Redis:
1. `php-redis` (apt package in WordPress Dockerfile)
2. `WP_REDIS_HOST` / `WP_REDIS_PORT` / `WP_CACHE` constants in `wp-config.php`
3. `wp plugin install redis-cache --activate` + `wp redis enable`

What does `wp redis enable` actually create on disk inside `/var/www/html/wp-content/`, and what breaks if ANY ONE of those 3 pieces is missing?

**Answer:**


---

#### Q48 `[Trap — Own Code]` (2 pts)
Look at your `redis/Dockerfile`:
```dockerfile
CMD [ \
  "--daemonize", "no", \
  "--protected-mode", "no", \
  "--bind", "0.0.0.0", \
  "--maxmemory", "256mb", \
  "--maxmemory-policy", "allkeys-lru" \
  ]
```
1. Why did you have to set `--protected-mode no` and `--bind 0.0.0.0`? Why is `--protected-mode no` NOT a catastrophic security hole in your current `docker-compose.yml` — and what single line added to `docker-compose.yml` WOULD turn it into a critical vulnerability?
2. What happens when Redis reaches `256mb` of cached data under `allkeys-lru` vs the default policy (`noeviction`)?

**Answer:**


---

#### Q49 `[Practical — Defense Proof]` (2 pts)
An evaluator says: *"Anyone can run a Redis container that sits idle! Prove to me right now that WordPress is ACTUALLY reading and writing cache keys in Redis when I reload the website."*
Give **TWO independent commands** you can run during defense to prove live Redis cache activity.

**Answer:**


---

### Section 3B — FTP Server (vsftpd)

#### Q50 `[Theory — Crucial]` (3 pts)
Explain **Active FTP vs Passive FTP**, and answer:
1. Why do we use **Passive mode (`pasv_enable=YES`)** in Dockerized FTP?
2. Why did you have to publish BOTH port `21:21` AND `21100-21110:21100-21110` in `docker-compose.yml`? What happens if you only publish `21:21` (can you log in? can you run `ls` or `put`?)?
3. What does `pasv_address=127.0.0.1` do — and in what exact scenario will `pasv_address=127.0.0.1` FAIL?

**Answer:**


---

#### Q51 `[Trap — Own Code]` (2 pts)
Look at `vsftpd.conf`:
```ini
chroot_local_user=YES
allow_writeable_chroot=YES
local_root=/var/www/html
secure_chroot_dir=/var/run/vsftpd/empty
```
1. What security purpose does `chroot_local_user=YES` serve?
2. What exact error happens when `ftpuser` tries to log in if you keep `chroot_local_user=YES` and **remove** `allow_writeable_chroot=YES`?
3. Why did you have to `mkdir -p /var/run/vsftpd/empty` in `ftp/Dockerfile`?

**Answer:**


---

#### Q52 `[Trap — Own Code]` (3 pts)
Look at your `ftp/tools/entrypoint.sh` AND `wordpress/tools/entrypoint.sh`:
- `ftp` runs `chgrp -R www-data /var/www/html && chmod -R g+w /var/www/html` on boot.
- `wordpress` downloads WordPress and runs `chown -R www-data:www-data /var/www/html` on boot.
- `ftpuser` was created with `useradd -M -d /var/www/html -s /bin/bash -g www-data "${FTP_USER}"`.

1. On a **brand-new cold boot** (`make fclean && make up`), trace the timing between `ftp` and `wordpress`. What happens when `ftpuser` tries to upload a file into `/var/www/html/wp-content/` right after `make up`? **Why?**
2. Why did you pass `-s /bin/bash` to `useradd` instead of `/usr/sbin/nologin`? What breaks in `vsftpd` (via PAM) if a user's shell isn't listed in `/etc/shells`?
3. Why is `local_umask=002` in `vsftpd.conf` important for files uploaded by `ftpuser`?

**Answer:**


---

#### Q53 `[Practical — Defense Proof]` (2 pts)
Write the exact sequence of steps/commands to prove to an evaluator that FTP works end-to-end with the WordPress volume:
1. Connect as `ftpuser`, upload a test file `test_ftp.txt` to `/var/www/html`.
2. Prove from the `wordpress` container (or via `curl -k https://aabouriz.42.fr/test_ftp.txt`) that the uploaded file immediately appears in the WordPress volume and is served!

**Answer:**


---

### Section 3C — Static Website (Lighttpd Calculator)

#### Q54 `[Trap — Own Code]` (3 pts)
Look at your `nginx.conf` for `/stcalc/`:
```nginx
location = /stcalc {
    return 301 /stcalc/;
}

location ^~ /stcalc/ {
    proxy_pass http://static:8080/;
```
1. Notice the **trailing slash** at the end of `proxy_pass http://static:8080/;`. What exact HTTP path does `lighttpd` receive when a user requests `https://aabouriz.42.fr/stcalc/`?
2. What exact HTTP path would `lighttpd` receive — and what HTTP status code would it return — if you **removed** that trailing slash (`proxy_pass http://static:8080;`)?
3. Why did you add `location = /stcalc { return 301 /stcalc/; }`? What happens without it if a user types `https://aabouriz.42.fr/stcalc` (no trailing slash)?

**Answer:**


---

#### Q55 `[Trap — Own Code]` (2 pts)
Look at `srcs/requirements/bonus/static/Dockerfile`:
```dockerfile
USER www-data
EXPOSE 8080
ENTRYPOINT [ "lighttpd" ]
CMD [ "-D", "-f", "/etc/lighttpd/lighttpd.conf" ]
```
1. Why does `lighttpd` succeed on port `8080` as `USER www-data`, whereas if you changed `server.port = 80` in `lighttpd.conf`, the container would crash immediately on startup?
2. What does the `-D` flag in `lighttpd -D` do, and why is it mandatory in Inception?
3. Look closely at `srcs/requirements/bonus/static/conf/lighttpd.conf` lines 6–13 (`mimetype.assign`). Spot the syntax bug!

**Answer:**


---

#### Q56 `[Theory]` (2 pts)
The subject says: *"Create a simple static website in the language of your choice except PHP (yes, PHP is excluded)."*
Wait: your calculator uses JavaScript (`<script>...</script>`) and runs interactively! If an evaluator asks: *"Is JavaScript allowed? Doesn't JS make it dynamic?"* — how do you explain the difference between **client-side static assets** (HTML/CSS/JS served directly by Lighttpd) vs **server-side dynamic rendering** (like PHP)?

**Answer:**


---

### Section 3D — Adminer

#### Q57 `[Trap — Own Code]` (3 pts)
Compare your two Nginx proxy blocks side by side:
```nginx
# Adminer
location ^~ /adminer/ {
    proxy_pass http://adminer:8080;
}

# Static
location ^~ /stcalc/ {
    proxy_pass http://static:8080/;
}

# WordPress PHP
location ~ \.php$ {
    include snippets/fastcgi-php.conf;
    fastcgi_pass wordpress:9000;
}
```
1. Why MUST `location ^~ /adminer/` use the `^~` modifier instead of a plain `location /adminer/`? Trace what happens on a request to `/adminer/index.php` WITHOUT `^~`!
2. Why does Adminer's `proxy_pass http://adminer:8080` have **NO** trailing slash, while Static's `proxy_pass http://static:8080/;` **HAS** a trailing slash? Connect your answer to how you built `adminer/Dockerfile`!

**Answer:**


---

#### Q58 `[Practical / Trap]` (2 pts)
You open `https://aabouriz.42.fr/adminer/` during defense and see the Adminer login form:
- **System:** MySQL / MariaDB
- **Server:** `???`
- **Username:** `???`
- **Password:** `???`
- **Database:** `???`

1. What exact values do you type for **Server** and **Username**?
2. What happens if you type `localhost` (or `127.0.0.1`) for Server? Why?
3. What happens if you type `mariadb` for Server and `root` for Username (with your correct `db_root_password`)? **Check your own `mariadb/tools/entrypoint.sh` before answering!**

**Answer:**


---

#### Q59 `[Theory]` (2 pts)
In `adminer/Dockerfile`, you run Adminer using `php -S 0.0.0.0:8080 -t /var/www/html` (PHP's built-in web server).
1. Why is `php -S` convenient for a single-user Adminer container, and what is its main limitation compared to Nginx + PHP-FPM in production?
2. Why didn't `adminer` need to mount `mariadb_data` or `wordpress_data`?

**Answer:**


---

#### Q60 `[Security / Architecture]` (2 pts)
You did NOT publish port `8080` on the host for `adminer` or `static` (nor port `9000` for `portainer`). Instead, you reverse-proxied all three through Nginx on port `443`.
Give **two strong architectural/security reasons** why reverse-proxying bonus web UIs through Nginx on `443` is much better than opening ports `8080`, `8081`, and `9000` directly on the host.

**Answer:**


---

### Section 3E — Portainer (Your Custom Bonus Service)

#### Q61 `[Defense Justification]` (2 pts)
The subject explicitly states for the 5th bonus service:
> *"Set up a service of your choice that you think is useful. During the defense, you will have to justify your choice."*

Give a crisp, convincing, real-world sysadmin justification for choosing **Portainer** for this Inception stack — AND explain how you obeyed the *"no pulling ready-made DockerHub images"* rule when building `portainer/Dockerfile`.

**Answer:**


---

#### Q62 `[Security — Crucial]` (3 pts)
Look at `docker-compose.yml` for Portainer:
```yaml
volumes:
  - /var/run/docker.sock:/var/run/docker.sock
  - portainer_data:/data
```
1. What IS `/var/run/docker.sock`, and why does Portainer need it mounted?
2. Why do security engineers say *"mounting `/var/run/docker.sock` inside a container is equivalent to giving that container root access to the host machine"*? Explain concretely how an attacker who compromises a container with `docker.sock` can read `/etc/shadow` on the host!
3. If an evaluator asks *"Wait, `/var/run/docker.sock:/var/run/docker.sock` is a bind mount — is that allowed?"*, how do you answer cleanly based on the subject text?

**Answer:**


---

#### Q63 `[Theory — Own Code]` (3 pts)
Look at your `nginx.conf` for `/portainer/`:
```nginx
location ^~ /portainer/ {
    proxy_pass http://portainer:9000/;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $http_host;
    ...
    proxy_read_timeout 86400;
}
```
1. Why did you add `proxy_http_version 1.1`, `Upgrade $http_upgrade`, and `Connection "upgrade"` for Portainer, when you did NOT need them for Adminer or Static? What specific Portainer UI features break without them?
2. Why did you set `proxy_read_timeout 86400;` (instead of Nginx's default 60s)?

**Answer:**


---

#### Q64 `[Trap — Own Code]` (2 pts)
Look at your `portainer/Dockerfile` `CMD`:
```dockerfile
CMD [ \
  "-H", "unix:///var/run/docker.sock", \
  "--data=/data", \
  "--http-enabled", \
  "--base-url=/portainer", \
  "--trusted-origins=https://aabouriz.42.fr" \
]
```
Explain the exact purpose of EACH of these three flags, and what specific symptom you get if you omit it:
1. `--http-enabled`
2. `--base-url=/portainer`
3. `--trusted-origins=https://aabouriz.42.fr`

**Answer:**


---

#### Q65 `[Trap — Real Defense Lifesaver]` (2 pts)
Suppose during your defense, the evaluator runs `make fclean && make up` (wiping `/home/aabouriz/data/portainer`), then spends **7 minutes** thoroughly checking your Mandatory part (Nginx, TLS, WordPress, MariaDB, persistence). Then they click `https://aabouriz.42.fr/portainer/`.
1. What happens to a fresh Portainer instance if nobody creates the initial admin account within **5 minutes** of startup?
2. What are **two ways** to handle/prevent this (one quick recovery command during defense, and one permanent fix using Docker secrets)?

**Answer:**


---

## End of Exam

When you finish answering (remember: `EASY` is valid when you take full responsibility!), save `FINAL_EXAM.md` and send me a message to grade your exam and deliver the final verdict (**READY TO PUSH** vs **MINI-EXAM**).
