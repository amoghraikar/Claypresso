# Claypresso — Deployment & Production Guide

Claypresso is deployed on **Vercel** with **Vercel Prisma PostgreSQL** at [https://claypressoblr.vercel.app](https://claypressoblr.vercel.app).

---

## 1. Vercel Deployment

### Prerequisites
- Vercel CLI (`npm i -g vercel`) or GitHub integration connected to `amoghraikar/Claypresso`.
- A connected **Prisma Postgres** database in Vercel Storage.
- `.vercelignore` excludes `claypresso_owner_app/build/` and other non-web artifacts so uploads stay small (~3–5 seconds).

### Environment Variables (Production)

| Variable | Required | Description |
|---|---|---|
| `DATABASE_URL` | Yes | Direct PostgreSQL connection string (used by Prisma CLI) |
| `DATABASE_URL_POOLED` | Recommended | Pooled connection string (preferred at runtime by `src/lib/prisma.ts`) |
| `AUTH_SECRET` | Yes | Random 32+ character signing secret for JWTs (fail-fast in prod) |
| `NEXT_PUBLIC_APP_URL` | Optional | Canonical URL (`https://claypressoblr.vercel.app`) |
| `GOOGLE_CLIENT_ID` | Optional | Web OAuth 2.0 Client ID (enables Google Sign-In button automatically) |
| `GOOGLE_CLIENT_SECRET` | Optional | Web OAuth 2.0 Client Secret |
| `GOOGLE_ANDROID_CLIENT_ID` | Optional | Android OAuth 2.0 Client ID (`com.claypresso.claypresso_owner`) |
| `ADMIN_ALLOWED_EMAILS` | Optional | Comma-separated Gmail addresses permitted in the Seller App |
| `RAZORPAY_KEY_ID` | Optional | Switches checkout from Direct UPI to live Razorpay |
| `RAZORPAY_KEY_SECRET` | Optional | Razorpay API secret |
| `RAZORPAY_WEBHOOK_SECRET` | Optional | Razorpay webhook HMAC secret |

### Database Sync

```bash
npx prisma generate
npx prisma db push      # Creates/updates tables including MediaAsset
npx prisma db seed      # Seeds 7 categories, default settings, and starter admin
```

### Deploy Command

```bash
npx tsc --noEmit && npm run lint && npm test && vercel --prod --yes
```

> **Performance Tip:** Functions default to US regions unless changed in **Vercel → Settings → Functions → Region**. Switching to **Mumbai (`bom1`)** significantly reduces API latency for Indian shoppers and the Seller App.

---

## 2. Direct UPI Setup (No Redeploy Needed)

1. Open the **Claypresso Seller App** → **More → Store Settings**.
2. Fill in **Your UPI ID**, **Payee Name**, and optional **WhatsApp Number** (with `91`).
3. Tap **Save Store Settings**.
4. `GET /api/settings/public` serves these live immediately on checkout and `/order-confirmation/[orderId]`.

---

## 3. Building the Seller Android APK

```bash
cd claypresso_owner_app
flutter analyze && flutter test
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols

# Rename & clean leftovers
mv -f build/app/outputs/flutter-apk/app-arm64-v8a-release.apk build/app/outputs/flutter-apk/Claypresso-Seller.apk
mv -f build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk build/app/outputs/flutter-apk/Claypresso-Seller-32bit.apk
rm -rf build/app/outputs/apk/release build/app/outputs/flutter-apk/*.sha1 build/app/outputs/flutter-apk/app-x86_64-release.apk build/app/intermediates
```

Install over USB:
```bash
adb install -r claypresso_owner_app/build/app/outputs/flutter-apk/Claypresso-Seller.apk
```
