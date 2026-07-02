# SmartUni — production deployment

Installable app packages talk to a **public backend URL**. You do not ship `flutter run` or `npm run dev` to users.

---

## Overview

| Piece | Dev (today) | Production (goal) |
|-------|-------------|-------------------|
| Backend | `node server.js` in a terminal | PM2 or cloud host — always on |
| App | `flutter run` | **APK / AAB / Windows .exe** |
| API URL | `10.74.4.101:3000` (LAN) | `https://your-domain.com` (internet) |

---

## Step 1 — Backend always running (no manual restart)

From the project folder:

```powershell
cd smartuni-backend
copy .env.example .env
# Edit .env with MySQL password and JWT_SECRET

cd ..\smartuni
.\scripts\install_backend_service.ps1
```

This uses **PM2** to keep `smartuni-api` running in the background. After code changes:

```powershell
cd smartuni-backend
npm run restart:pm2
```

Useful commands:

```powershell
npm run status:pm2
npm run logs:pm2
npm run stop:pm2
```

---

## Step 2 — Backend on the internet

Your phone (with the release APK) must reach the API over the internet, not only on Wi‑Fi.

### Option A — Cloud server (recommended)

1. Rent a small VPS (DigitalOcean, AWS Lightsail, Azure, etc.) or use **Railway** / **Render**.
2. Install Node 20 + MySQL (or use managed MySQL).
3. Upload `smartuni-backend`, set `.env`, run:

```bash
npm install --omit=dev
npm run start:pm2
```

4. Open port **3000** (or put **nginx** in front with HTTPS on 443).
5. Point a domain, e.g. `https://api.youruniversity.edu`.

### Option B — Cloudflare Tunnel (free, no open ports)

Good for testing or small deployments from your PC or a server:

1. Install [cloudflared](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/).
2. With backend on port 3000:

```powershell
cloudflared tunnel --url http://localhost:3000
```

3. Use the `https://….trycloudflare.com` URL as your `API_BASE_URL` (or bind a custom domain in Cloudflare).

### Option C — Docker

```powershell
cd smartuni-backend
docker build -t smartuni-api .
docker run -d -p 3000:3000 --env-file .env --name smartuni-api smartuni-api
```

Deploy the same image to Railway, Render, Fly.io, etc.

**HTTPS:** Production apps should use `https://` in `API_BASE_URL` (Let's Encrypt via nginx or your cloud provider).

---

## Step 3 — Build installable app (no `flutter run`)

1. Copy and edit production config:

```powershell
cd smartuni
copy config\production.env.example config\production.env
notepad config\production.env
```

Set:

```env
API_BASE_URL=https://api.yourdomain.com
```

2. Build:

```powershell
.\scripts\build_release.ps1
```

Output:

- **Android APK:** `build\app\outputs\flutter-apk\app-release.apk` — share/install on phones
- **Play Store:** `.\scripts\build_release.ps1 -Target appbundle`
- **Windows desktop:** `.\scripts\build_release.ps1 -Target windows`

Users install the APK/exe like any normal app. No Flutter or Node on their device.

---

## Step 4 — MySQL in production

- Use a managed database (PlanetScale, AWS RDS, Azure MySQL) or MySQL on the same VPS.
- Set `DB_HOST`, `DB_USER`, `DB_PASSWORD`, `DB_NAME` in `.env`.
- The server runs migrations on startup (`ensureUserProfileColumns`, etc.).

---

## Quick checklist

- [ ] `.env` configured on server
- [ ] Backend running with PM2 or Docker
- [ ] Public URL works: `https://your-api.com/ping`
- [ ] `config\production.env` has the same URL
- [ ] `.\scripts\build_release.ps1` completed
- [ ] Install APK on a phone **not** on your home Wi‑Fi and test login

---

## Still developing locally?

Keep using:

```powershell
# Terminal 1 — backend (or use PM2)
cd smartuni-backend
npm start

# Terminal 2 — app on device/emulator
cd smartuni
flutter run
```

When your Wi‑Fi IP changes: `.\scripts\update_dev_ip.ps1`
