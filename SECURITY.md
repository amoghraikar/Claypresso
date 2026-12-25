# Security Policy

## Reporting a Vulnerability

If you discover a security vulnerability in Claypresso, please notify us privately rather than opening a public issue:
- **Email**: `security@claypresso.com`
- Please include reproduction steps and affected routes/screens.

---

## Security Architecture & Defenses

### 1. Authentication & Fail-Fast Secrets
- JWTs are signed with `HS256` using `AUTH_SECRET` (`jose`). Production throws immediately if `AUTH_SECRET` is missing.
- Passwords are hashed with `bcryptjs` (random 36-byte unguessable hashes are assigned to Google-only users).
- Website sessions use `HttpOnly`, `SameSite=Lax`, `Secure` (production) cookies (`claypresso_auth_token`).
- Seller App stores its Bearer JWT in encrypted Android Keystore (`flutter_secure_storage`).

### 2. Strict Role & Account Separation
- Storefront registration (`POST /api/auth/register`) and web Google OAuth (`forAdmin: false`) always assign `role: 'CUSTOMER'`.
- Mobile Google OAuth (`POST /api/auth/google/mobile`) strictly permits only existing DB `ADMIN` users or emails listed in `ADMIN_ALLOWED_EMAILS`.
- Guest checkout and guest custom commission requests are disabled; orders, payments, and quote approvals verify auth + resource ownership.

### 3. Zero Client-Trusted Pricing & Atomic Stock
- Order totals, shipping (`₹60`, free at `₹500+`), and discounts are computed strictly server-side.
- Inventory decrements happen atomically inside `prisma.$transaction` on order verification or owner **Mark Paid**.
- Mock/sandbox payment verification is blocked in production (`NODE_ENV === 'production'`).
- Webhook and OAuth state comparisons use length-checked `crypto.timingSafeEqual`.

### 4. File Upload Hardening
- `POST /api/upload` requires authentication (`ADMIN` role required for `folder=products`), rate-limits (`20 req/min`), caps size (`5 MB`), checks extension/MIME allowlists, and inspects **magic bytes** (JPEG, PNG, GIF, WebP).
- On Vercel, images persist in PostgreSQL (`MediaAsset`) and are served via `GET /api/media/[id]` with `X-Content-Type-Options: nosniff` and immutable caching.

### 5. Rate Limiting & Tracking Privacy
- Sliding-window rate limiting (`src/lib/rateLimit.ts`) protects `/api/auth/login`, `/api/auth/google/mobile`, `/api/upload`, and `/api/orders/track`.
- Order tracking requires order number plus either matching email or exact last-10-digit phone number.

---

## Supported Versions

| Version | Supported |
|---|---|
| 0.2.x (Current) | :white_check_mark: |
