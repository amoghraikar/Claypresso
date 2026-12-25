# Claypresso Backend Utilities (`src/lib/`)

This directory houses backend modules, integrations, and helper libraries used by Server Components and API Route Handlers.

---

## Modules Overview

### 1. `prisma.ts`
- Lazily initialized Prisma 7 singleton backed by `@prisma/adapter-pg` (`PrismaPg`).
- Prefers `DATABASE_URL_POOLED`, caps pool size (`max: 5`), and caches on `globalThis` in both dev and production.

### 2. `auth.ts`
- Stateless authentication utilities powered by `jose` JWT and `bcryptjs` using `AUTH_SECRET` (fail-fast in production).
- Supports both HTTP-only cookie (`claypresso_auth_token`) and `Authorization: Bearer <jwt>` headers (used by the Seller App).

### 3. `googleOAuth.ts`
- Google ID token verification via Google's official JWKS (`jose`), `isAllowedAdminEmail`, `findOrCreateGoogleUser` (strict customer vs admin separation), and `safeRelativeRedirect`.

### 4. `validation.ts`
- Shared Zod 4 request validation schemas across auth, orders, inventory, discounts, and products.

### 5. `shipping.ts`
- Domestic shipping fee calculator (free at `₹500+`, flat `₹60` under `₹500`), courier tracking URL builder (`India Post`, `DTDC`, `Blue Dart`, `Delhivery`), and 6-digit Indian pincode validator.

### 6. `storage/storageService.ts`
- Magic-byte image verification (JPEG, PNG, GIF, WebP), `5 MB` cap, MIME/extension allowlists.
- Persists to PostgreSQL `MediaAsset` (`/api/media/<id>`) on Vercel, or local disk (`public/uploads/`) in local dev.

### 7. `rateLimit.ts`
- In-memory sliding-window rate limiter with per-record `windowMs` GC and `.unref()` timers.

### 8. `payments/` & `notifications/`
- Decoupled Razorpay HMAC provider (mock verification disabled in production) and order notification helpers.
