# Installation (Phase 2 — Infrastructure)

Target: Ubuntu 24.04 LTS VPS, 2 vCPU / 4 GiB RAM / 32 GB disk.

## Memory budget
Each container has a hard memory limit, so the stack cannot use more than about 2 GiB:

| Service | Limit |
|---|---|
| n8n | 1 GiB |
| Postgres | 512 MiB |
| Backend | 256 MiB |
| Caddy | 128 MiB |
| Backup | 128 MiB |

That leaves room for the OS. If the VPS already runs other workloads, check `free -h` before starting.

## 1. DNS
Create two **A records** that point to the VPS IP, for example `n8n.yourdomain.com` and `api.yourdomain.com`. Caddy obtains HTTPS certificates automatically, but only after DNS resolves.

## 2. Server prerequisites
```bash
sudo apt update && sudo apt -y upgrade
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER   # log out and back in afterwards
sudo ufw status   # if already active, ports 80/443 are probably open for the existing Nginx
```
Only enable ufw if it is not active yet, and **always allow OpenSSH first** so you don't lock yourself out:
```bash
sudo ufw allow OpenSSH && sudo ufw allow 80,443/tcp && sudo ufw enable
```

Swap is a safety net for a 4 GiB box. Skip this step if the VPS already has swap:
```bash
sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

## 3. Get the code
```bash
git clone https://github.com/nhan0x/TikTok-Live-Revenue-Monitor.git
cd TikTok-Live-Revenue-Monitor
git checkout main          # use `staging` for testing new features
```

## 4. Configure
```bash
cp .env.example .env
chmod 600 .env
nano .env
```
- Generate every `change-me` value with `openssl rand -hex 32`.
- **Back up `N8N_ENCRYPTION_KEY`** somewhere safe. Without it, n8n's saved credentials cannot be decrypted.
- Leave the TikTok variables empty until Phase 3.

## 5. Start
```bash
docker compose -f infrastructure/docker-compose.yml --env-file .env up -d --build
```

## 5b. Reverse proxy and HTTPS

**The current VPS already runs Nginx on ports 80/443.** The stack therefore does **not** start Caddy. The host's Nginx proxies to the containers instead:
- n8n listens on `127.0.0.1:5678`
- the backend listens on `127.0.0.1:3000`

Both are bound to localhost only, so they are not reachable from the internet directly.

```bash
sudo cp infrastructure/nginx/tiktok-monitor.conf /etc/nginx/sites-available/
sudo ln -s /etc/nginx/sites-available/tiktok-monitor.conf /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
sudo apt install -y certbot python3-certbot-nginx   # skip if certbot already installed
sudo certbot --nginx -d n8n.forestbooking.name.vn -d api.forestbooking.name.vn
```

- `nginx -t` must print `syntax is ok` before you reload. A broken config could take down the existing websites.
- Certbot only touches the two `server` blocks for these subdomains.

*Fresh VPS with nothing on 80/443:* skip Nginx and add `--profile caddy` to the `up` command instead.

## 6. Verify
```bash
bash scripts/healthcheck.sh
```
Every line should read `OK`. Then open `https://n8n.yourdomain.com` and create the n8n owner account.

## Backups
- The `backup` service writes a daily `pg_dump` of both databases into `./backups`.
- It keeps 7 daily, 4 weekly and 6 monthly dumps.
- If the container logs show a permission error, run `sudo chown -R 999:999 backups`.
- Copy `./backups` off the server regularly (rsync or object storage). A backup that lives only on the same VPS is not a real backup.

Restore example:
```bash
gunzip -c backups/last/tiktok_monitor-latest.sql.gz | \
  docker compose -f infrastructure/docker-compose.yml --env-file .env exec -T postgres psql -U "$POSTGRES_USER" -d tiktok_monitor
```

## Updating
```bash
git pull
docker compose -f infrastructure/docker-compose.yml --env-file .env up -d --build
```
