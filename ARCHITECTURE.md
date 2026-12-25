# Claypresso — System Architecture & Technical Design

## 1. High-Level Architecture

Claypresso is a unified full-stack commerce system consisting of:
- **Customer Storefront** (`src/app/`): Next.js 15 App Router website served from Vercel (`https://claypressoblr.vercel.app`).
- **Owner Seller Android App** (`claypresso_owner_app/`): Flutter Android app communicating with `/api/admin/*`, `/api/upload`, `/api/categories`, and `/api/auth/google/*` over HTTPS using Bearer JWTs.
- **Database** (`prisma/schema.prisma`): Serverless PostgreSQL via Prisma 7.10.1 + `@prisma/adapter-pg`.
- **Media Storage** (`src/lib/storage/storageService.ts`): PostgreSQL `MediaAsset` byte storage served via `/api/media/[id]` with immutable Edge CDN caching (`max-age=31536000, immutable`) on Vercel; local disk (`public/uploads/`) in local dev.

```text
Customer Browser (Web/Mobile)         Owner Android App (Flutter)
   │  HttpOnly Cookie Auth                │  Bearer JWT (Encrypted Keystore)
   │                                      │  Persistent HTTP Keep-Alive Client
   └──────────────┬───────────────────────┘
                  ▼
     Next.js 15 App Router (Vercel)
      ├── Server Components (/, /shop, /product/[slug])
      ├── StorefrontShell (hides Header/Footer/Cart on /admin/*)
      └── API Route Handlers (/api/*)
            ├── Prisma 7 Singleton (DATABASE_URL_POOLED, max: 5)
            ├── Media Storage (Postgres MediaAsset -> /api/media/[id])
            ├── Direct UPI Checkout + Optional Razorpay Provider
            └── Optional Google OAuth 2.0 (JWKS via jose)
                  │
                  ▼
      Vercel Prisma PostgreSQL (db.prisma.io:5432)
```

---

## 2. Database Connection Pooling (Prisma 7)

`src/lib/prisma.ts` uses a **lazily initialized `Proxy`** wrapping a singleton `PrismaClient` backed by `PrismaPg`:
- Prefers `DATABASE_URL_POOLED` over `DATABASE_URL`.
- Caps the pool at `max: 5` connections per worker.
- Always caches the instance on `globalThis` (in **both** development and production) so Next.js build workers and warm serverless functions reuse one pool instead of hitting Postgres `P2037` connection exhaustion.
- Defers reading `DATABASE_URL` until the first query so unit tests and static build analysis can import modules without requiring live DB env vars.

---

## 3. Storefront Separation & Motion

- **Customer vs. Admin Isolation**: `StorefrontShell` hides the customer Header, Footer, and CartDrawer on `/admin/*`, and customer pages contain zero admin portal links.
- **No Custom Cursor**: Removed custom cursor overlays in favor of native browser pointers for clarity and responsiveness.
- **Touch & Reduced Motion**: Animations respect `prefers-reduced-motion` and mobile touch viewports.

---

## 4. Order & Direct UPI Payment Flow

1. Customer must be signed in (`POST /api/orders` returns `401` for guests).
2. Server validates items/address/pincode with Zod, enforces India-only delivery, recalculates subtotal/shipping (`₹60`, free at `₹500+`), and creates a `PENDING` order in PostgreSQL.
3. **Direct UPI Mode** (active when Razorpay keys are not set):
   - Client redirects straight to `/order-confirmation/[orderId]`.
   - Page fetches `/api/settings/public` (`upiId`, `upiPayeeName`, `whatsappNumber`), generates a local scannable UPI QR code using `qrcode`, provides a `upi://pay?...` deep link, Copy UPI ID button, and optional WhatsApp screenshot link.
   - Owner taps **Confirm Payment Received (Mark Paid)** in the Seller App → `PATCH /api/admin/orders/[id]` atomically deducts product/variant stock inside `prisma.$transaction`, marks payment `PAID` (`provider: 'DIRECT_UPI'`), and advances `PENDING` → `PROCESSING`.
4. **Razorpay Mode** (automatically activates when `RAZORPAY_KEY_ID` + `RAZORPAY_KEY_SECRET` are set):
   - Creates Razorpay order via `/api/payments/create-session`, opens checkout widget, and verifies HMAC-SHA256 signature at `/api/payments/verify`.

---

## 5. Persistent Media Upload Pipeline

Because Vercel's serverless filesystem (`/var/task`) is read-only:
- `POST /api/upload` authenticates the caller (requiring `ADMIN` for `folder=products`), applies rate limiting (`20 req/min`), and inspects file size (`<= 5 MB`), extension, MIME type, and **binary magic bytes** (JPEG, PNG, GIF, WebP).
- When running on Vercel (`process.env.VERCEL`) or with `STORAGE_DRIVER=db`, the file is saved in `MediaAsset` inside PostgreSQL and returns `/api/media/<id>`.
- `GET /api/media/[id]` streams the bytes with `Content-Type`, `X-Content-Type-Options: nosniff`, and `Cache-Control: public, max-age=31536000, immutable`.

---

## 6. Authentication & Optional Google OAuth

- **Standard Auth**: Email/password with `bcryptjs` and `HS256` JWTs signed via `AUTH_SECRET` (fail-fast in production if unset).
- **Web Sessions**: Stored in `claypresso_auth_token` (`HttpOnly`, `SameSite=Lax`, `Secure` in prod). `/account`, `/checkout`, and `/custom/request` hydrate sessions from `/api/auth/me`.
- **Seller App Sessions**: Bearer JWT stored in encrypted Android Keystore via `flutter_secure_storage`.
- **Google OAuth 2.0**:
  - `GET /api/auth/google/status` reports `{ webEnabled, mobileEnabled, clientId }`.
  - Both web and Seller App automatically hide the **Continue with Google** button when unconfigured.
  - Web callback always creates `CUSTOMER` accounts; mobile endpoint strictly requires an existing DB `ADMIN` or an email in `ADMIN_ALLOWED_EMAILS`.
