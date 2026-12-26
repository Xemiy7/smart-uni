# SmartUni

A cross-platform university management app, built as my final-year Software Engineering project at Lead City University. Students, staff, vendors and administrators each get their own dashboard, and campus payments (feeding credits, vendor payments and student-to-student transfers) run on QR codes protected by a transaction PIN.

## What it does

- **Students:** registration with faculty and department, profile and results, announcements, a wallet with transaction history and receipts, feeding credits paid by QR at campus vendors, QR transfers to other students with a daily limit, file uploads and a scannable social card to connect with classmates.
- **Vendors:** set a price and show a payment QR, scan to check a balance, see today's earnings and request withdrawals.
- **Staff:** message students by department or individually.
- **Administrators:** approve registrations, manage users, broadcast announcements, upload resources and review transactions; a super-admin manages the other admins.
- **Security:** bcrypt-hashed passwords, JWT authentication with role-based route guards, a separate PIN for payments, and secure on-device storage with optional biometric unlock.

## Structure

| Folder | What it is |
|---|---|
| `smartuni/` | Flutter app (Android, iOS, web, Windows, macOS, Linux): Provider state, Dio/HTTP API client, `mobile_scanner` and `qr_flutter` for QR flows |
| `smartuni-backend/` | Node.js + Express 5 REST API with MySQL (`mysql2`), Socket.IO for live notifications, Multer uploads, PM2 config and a Dockerfile |

The database schema (users, students, staff, vendors, wallets, transactions, QR payments, results, announcements, notifications, faculties, departments, courses) is in `smartuni-backend/schema.sql`.

## Run it locally

Backend (needs MySQL):

```bash
cd smartuni-backend
cp .env.example .env      # set DB credentials and JWT_SECRET
mysql -u root -p smartuni < schema.sql
npm install
npm run dev
```

App:

```bash
cd smartuni
flutter pub get
flutter run
```

Set the API address in `smartuni/lib/config/`. `smartuni/DEPLOYMENT.md` covers running the backend permanently with PM2 and building release packages.
