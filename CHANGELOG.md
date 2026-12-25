# Changelog

All notable changes to Claypresso are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [0.2.0] - 2026-12-25

### Added
- **Direct UPI / QR Checkout & Mark Paid Flow (₹0 Fees)**:
  - Added `GET /api/settings/public` exposing non-sensitive storefront & UPI settings (`upiId`, `upiPayeeName`, `whatsappNumber`, `razorpayEnabled`).
  - Added **Direct UPI Payments** card in Seller App **More → Store Settings** (`settings_screen.dart`).
  - Updated `/order-confirmation/[orderId]` to generate a local scannable UPI QR code (`qrcode`), Copy UPI ID & order reference buttons, `upi://pay?...` deep link, WhatsApp screenshot button, and live DB order refresh.
  - Added **Confirm Payment Received (Mark Paid)** button in Seller App `orders_tab.dart`; `PATCH /api/admin/orders/[id]` atomically deducts stock, records `DIRECT_UPI` payment, and advances `PENDING` → `PROCESSING`.
- **Persistent Serverless Media Storage**:
  - Added `MediaAsset` table to `prisma/schema.prisma`.
  - Updated `StorageService` to store uploads in PostgreSQL on Vercel (fixes `EROFS: read-only file system`).
  - Added `GET /api/media/[id]` with immutable CDN caching headers (`max-age=31536000, immutable`).
- **Website Brand Favicon**:
  - Generated `src/app/favicon.ico` (`16/32/48`), `src/app/icon.png` (`512×512`), and `src/app/apple-icon.png` (`180×180`) from the Claypresso emblem.
- **Bestsellers & New Drops Management**:
  - Exposed `badges` in `GET /api/admin/products`.
  - Added **Highlight on Website** switches (**Bestseller** / **New Drop**) in Seller App product form and a 1-tap **★ Star** toggle on each product card.
- **Category Selection & Filtering in Seller App**:
  - Replaced hidden dropdown with always-visible tappable **Category \*** pills (with retry banner on offline/error) and a horizontal category filter bar on the Catalog tab.
- **Google OAuth 2.0 (Auto-Hidden When Unconfigured)**:
  - Implemented `src/lib/googleOAuth.ts` (JWKS verification via `jose`), web routes (`/api/auth/google`, `/callback`), mobile route (`/api/auth/google/mobile`), status route (`/api/auth/google/status`), and unit tests.
  - Automatically hides the **Continue with Google** button and `OR` divider on both web and Seller App while unconfigured.
- **Owner Android Seller App (`claypresso_owner_app/`)**:
  - Built full Flutter app styled to match website tokens, custom adaptive Android icon & splash screen, encrypted JWT storage, Camera + multi-Gallery uploads, clean Create Account UX without developer jargon, and renamed release APKs (`Claypresso-Seller.apk` / `Claypresso-Seller-32bit.apk`).
- **Prisma 7 Migration & CI**:
  - Migrated to Prisma 7.10.1 + PostgreSQL (`@prisma/adapter-pg`, `prisma.config.ts`).
  - Added Vitest unit tests (`21/21` passing) and `.github/workflows/ci.yml`.
  - Added `.vercelignore` keeping Vercel deploys fast (~3–5s uploads).

### Changed
- **Seller App Latency & Double-Tap Fixes**:
  - Switched `ApiService` to a persistent HTTP keep-alive `http.Client` with a 5-minute category cache.
  - Switched `HomeShell` to `IndexedStack` so tab switches are instant with zero re-fetching.
  - Added `_sheetOpen` tap-guards preventing duplicate stacked sheets and opened Product/Order sheets immediately while loading full details in the background.
  - Added optimistic UI updates for stock `+ / -` and **★ Bestseller** toggles.
- **Customer & Admin Separation**:
  - Disabled guest checkout and guest custom requests; users must sign in or register.
  - Removed custom cursor and static product/category fallbacks in `productDbService.ts`.
  - Removed unused demo customer autofill helper from `AuthCard.tsx`.

### Fixed
- **Missing Spacing Tokens**: Restored `--space-5: 20px`, `--space-7: 28px`, and `--space-14: 56px` in `src/styles/tokens.css`, fixing zero-padding collapse across 27+ CSS rules (including `/account/orders/[orderId]` Delivery Address & Payment Method card).
- **Order Detail Card UI**: Added vertical divider on desktop, styled `Paid` / `Pending Verification` pill, and **View UPI QR / Payment Details →** link.
- **Prisma Connection Exhaustion (`P2037`)**: Always cache singleton on `globalThis` (including production), prefer `DATABASE_URL_POOLED`, and cap pool size (`max: 5`).
- **Homepage Resilience**: Refactored category bento grid in `src/app/page.tsx` to skip missing indices gracefully instead of crashing on empty results.
- **Mobile Layout Fixes**: Resolved `ProductCard` badge/heart overlap, price/shipping clipping, and invisible `GRID` button contrast.
- **Hardened Security**: Fail-fast `AUTH_SECRET` in production, auth + ownership checks on payments and custom quote approvals, rate-limited exact-phone order tracking, and disabled mock payment verification in production.

---

## [0.1.0] - 2026-09-14

### Added
- Initial Next.js 15 App Router storefront, scrapbook bento homepage, catalog, cart drawer, checkout, custom order request flow, admin dashboard, and Prisma schema.
