# Claypresso — Handmade Polymer Clay Atelier & E-Commerce Platform

> **"Little things. Big personality."**  
> An independent polymer clay accessories studio in Bangalore, India crafting small-batch bag charms, keychains, mini phone straps, magnets, trays, badges, hair pins, and bespoke custom gifts.

**Live Storefront:** [https://claypressoblr.vercel.app](https://claypressoblr.vercel.app)

[![Next.js](https://img.shields.io/badge/Next.js-15-black?style=flat&logo=next.js)](https://nextjs.org/)
[![React](https://img.shields.io/badge/React-19-blue?style=flat&logo=react)](https://react.dev/)
[![Prisma](https://img.shields.io/badge/Prisma-7.10.1-2D3748?style=flat&logo=prisma)](https://www.prisma.io/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Vercel%20Prisma-336791?style=flat&logo=postgresql)](https://www.postgresql.org/)
[![Flutter](https://img.shields.io/badge/Flutter-Seller%20Android%20App-02569B?style=flat&logo=flutter)](https://flutter.dev/)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.7-blue?style=flat&logo=typescript)](https://www.typescriptlang.org/)

---

## Overview

Claypresso consists of **two apps** sharing one live backend and PostgreSQL database:

1. **Customer Storefront (`src/`)** — Next.js 15 App Router website with Claymorphic / scrapbook bento design, responsive mobile layouts, customer account auth (email/password + optional Google OAuth), cart & account-required checkout, **Direct UPI / QR** payments (₹0 fees, zero KYC; Razorpay also wired when keys are added), bespoke custom commissions, and order tracking.
2. **Owner Seller App (`claypresso_owner_app/`)** — Dedicated Flutter Android app styled to match the website (`Claypresso-Seller.apk`), giving the studio owner mobile control over orders, **Confirm Payment Received (Mark Paid)**, product catalog with real Camera/Gallery uploads, categories, **Bestseller / New Drop** toggles, stock adjustments, custom quotes, discounts, reviews, customers, team access, and **Store Settings (including Direct UPI ID & WhatsApp)**.

---

## Key Features

### Customer Storefront
- **Editorial Scrapbook Bento Homepage**: Dynamic DB-backed sections for **Bestsellers**, **New Arrivals**, category discovery (`Keychain Charms`, `Charms`, `Mini Phone Charms`, `Magnets`, `Trays`, `Badges`, `Hair Pins`), studio polaroids, and bespoke commission callout. No static fake products are shown when the catalog is empty.
- **Shop & Catalog Filtering**: Filter by category, collection (`bestsellers`, `new-arrivals`, price tiers), and stock status with responsive mobile cards.
- **Cart & Account-Required Checkout**: Slide-out cart drawer with free shipping progress (`₹500+`). Guest checkout and guest custom requests are disabled — customers sign in or create an account (`/account/login`, `/account/register`), preserving their cart via `?redirect=`.
- **Direct UPI / QR Payments (₹0 Fees)**: After placing an order, customers see a locally generated scannable **UPI QR code**, **Copy UPI ID**, **`Pay in UPI App`** deep link (`upi://pay?...`), and optional **Send Screenshot on WhatsApp** button. Razorpay checkout automatically takes over if live keys are added later.
- **Optional Google OAuth 2.0**: Built with JWKS verification via `jose`; the **Continue with Google** button stays automatically hidden on both web and mobile until `GOOGLE_CLIENT_ID` / `GOOGLE_CLIENT_SECRET` are configured on Vercel.
- **Order History & Tracking**: DB-backed order history under `/account`, detailed order page (`/account/orders/[orderId]`) with UPI payment link & status pill, and rate-limited guest tracking (`/track-order`) requiring order number + matching email or exact last-10-digit phone number.
- **Custom Commissions (`/custom/request`)**: Authenticated multi-field request form with reference image uploads and quote approval flow.

### Owner Android Seller App (`claypresso_owner_app/`)
- Matching Claypresso palette (`#FFF6EE` ivory, `#F2E8DE` cream, `#F6D9C8` peach, `#E6A7A1` blush, `#3E2A1F` espresso, `#8D5A3C` warm brown), `Fraunces` + `DM Sans`, custom launcher icon & splash screen.
- Encrypted JWT storage (`flutter_secure_storage`) with persistent HTTP keep-alive client, `IndexedStack` instant tab switching, in-memory category caching, tap-guards against double-opening sheets, and optimistic stock/bestseller updates.
- Real Camera & multi-Gallery photo uploads saved persistently to PostgreSQL (`MediaAsset` → `/api/media/[id]`).
- Full catalog CRUD with tappable **Category \*** pills, horizontal category filter bar, **Bestseller** & **New Drop** switches, and a 1-tap **★ Star** toggle on each product card.
- Orders management with **Confirm Payment Received (Mark Paid)** (atomically marks `PAID` + `PROCESSING` and decrements stock), courier assignment (`India Post`, `DTDC`, `Blue Dart`, `Delhivery`), and tracking numbers.
- Store settings for studio status, shipping rates, announcement banner, **UPI ID**, **Payee Name**, and **WhatsApp Number**.

---

## Tech Stack

| Layer | Technology |
|---|---|
| **Web Framework** | Next.js 15 (App Router, RSC & Route Handlers) |
| **UI** | React 19, Vanilla CSS Modules, Design Tokens (`src/styles/tokens.css`) |
| **Icons & QR** | Lucide React, `qrcode` (local client-side UPI QR generation) |
| **Database & ORM** | Prisma 7.10.1 + PostgreSQL (`@prisma/adapter-pg`, `prisma.config.ts`) |
| **Auth** | `jose` JWT (`HS256`), HTTP-only cookies + Bearer tokens, `bcryptjs`, optional Google OAuth 2.0 |
| **Validation** | Zod 4 (`src/lib/validation.ts`) |
| **Media Storage** | PostgreSQL `MediaAsset` (`GET /api/media/[id]`) on Vercel; local disk (`public/uploads/`) in local dev |
| **Testing & CI** | Vitest (`src/lib/__tests__/*.test.ts`), ESLint, TypeScript, GitHub Actions (`.github/workflows/ci.yml`) |
| **Mobile App** | Flutter (Android, `com.claypresso.claypresso_owner`), `flutter_secure_storage`, `image_picker`, `google_sign_in` |

---

## Directory Structure

```text
Claypresso/
├── prisma/
│   ├── schema.prisma          # PostgreSQL schema (Users, Products, Orders, MediaAsset, etc.)
│   └── seed.ts                # Seeder for categories, settings, and starter admin
├── prisma.config.ts           # Prisma 7 CLI & migration configuration
├── claypresso_owner_app/      # Dedicated Flutter Android Seller App
│   ├── lib/screens/           # auth, home_shell, dashboard, orders, products, custom, more/*
│   ├── lib/services/          # Keep-alive ApiService with secure storage & category caching
│   └── build/app/outputs/flutter-apk/  # Claypresso-Seller.apk & Claypresso-Seller-32bit.apk
├── src/
│   ├── app/
│   │   ├── favicon.ico / icon.png / apple-icon.png  # Generated Claypresso brand icons
│   │   ├── account/           # AuthCard (login/register), order history, order detail
│   │   ├── admin/             # Isolated web admin portal (storefront header/footer hidden)
│   │   ├── api/               # REST API routes (auth, google, media, settings, orders, admin)
│   │   ├── checkout/          # Account-required checkout with Direct UPI / Razorpay switch
│   │   ├── order-confirmation/# Direct UPI QR code, deep link, WhatsApp screenshot button
│   │   ├── custom/            # Bespoke custom commission request & quote approval
│   │   ├── shop/ & product/   # Storefront catalog & product detail pages
│   │   └── track-order/       # Rate-limited order tracking
│   ├── components/            # StorefrontShell, Header, Footer, CartDrawer, ProductCard, UI
│   ├── lib/                   # prisma, auth, googleOAuth, storage, payments, rateLimit, validation
│   ├── services/              # productDbService (no static fallbacks), authService, orderService
│   └── styles/                # tokens.css (--space-1..40, colors, shadows) & globals.css
├── .github/workflows/ci.yml   # Automated CI (typecheck, lint, test, build)
├── .vercelignore              # Excludes Flutter build artifacts from Vercel uploads
└── docs/                      # Detailed technical documentation
```

---

## Getting Started

```bash
npm install
cp .env.example .env           # Add PostgreSQL DATABASE_URL and AUTH_SECRET
npx prisma generate
npx prisma db push
npm run db:seed                # Seeds categories, site settings, and starter admin
npm run dev
```

Open [http://localhost:3000](http://localhost:3000).

### Verification Commands

```bash
npx tsc --noEmit
npm run lint
npm test
npm run build
```

---

## Documentation Index

- [System Architecture](ARCHITECTURE.md)
- [API Reference](docs/API.md)
- [Authentication & OAuth](docs/AUTHENTICATION.md)
- [Database Schema](docs/DATABASE.md)
- [Payments (Direct UPI & Razorpay)](docs/PAYMENTS.md)
- [Design System](docs/DESIGN_SYSTEM.md)
- [Custom Orders](docs/CUSTOM_ORDERS.md)
- [Shipping & Fulfillment](docs/SHIPPING.md)
- [Testing Guide](docs/TESTING.md)
- [Seller Android App](claypresso_owner_app/README.md)
- [Deployment Guide](DEPLOYMENT.md)
- [Security Policy](SECURITY.md)
- [Changelog](CHANGELOG.md)
