# SmartUni

[![Backend tests](https://github.com/Xemiy7/smart-uni/actions/workflows/backend-tests.yml/badge.svg)](https://github.com/Xemiy7/smart-uni/actions/workflows/backend-tests.yml)
[![App tests](https://github.com/Xemiy7/smart-uni/actions/workflows/app-tests.yml/badge.svg)](https://github.com/Xemiy7/smart-uni/actions/workflows/app-tests.yml)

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
node scripts/create-admin.js "Admin" admin@example.com 'a-strong-password'   # first admin
npm run dev
```

App:

```bash
cd smartuni
flutter pub get
flutter run
```

Set the API address in `smartuni/lib/config/`. `smartuni/DEPLOYMENT.md` covers running the backend permanently with PM2 and building release packages.

## Tests

The backend has API tests written with Jest and Supertest. They run against a real MySQL database, because the payment code relies on MySQL transactions and row locks, and a mock would not show whether two payments at the same moment can spend the same money. GitHub Actions runs them on every push that touches the backend.

They cover login and account status, student registration, who may edit an account, PIN setup and change, admin creation, wallet privacy, QR transfers (PIN, daily limit, paying out once when a QR code is scanned several times at once, never going below zero), feeding payments and direct vendor payments.

To run them locally, start a throwaway MySQL and run the suite:

```bash
docker run -d --name smartuni-test-db -e MYSQL_ROOT_PASSWORD=test -p 127.0.0.1:3399:3306 mysql:8.0
cd smartuni-backend
npm test
```

The tests create and wipe a database called `smartuni_test`, and refuse to run against a database whose name does not contain "test". Connection settings can be changed with `DB_HOST`, `DB_PORT`, `DB_USER` and `DB_PASSWORD`.

The Flutter app has unit and widget tests for matric number parsing and student levels, receipt and transaction display (including the receipt widgets), the social-card QR code, social ranks, role helpers and the data models. Run them with:

```bash
cd smartuni
flutter test
```
