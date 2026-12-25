# Claypresso REST API Reference

Base URL: `https://claypressoblr.vercel.app/api` (Production) or `http://localhost:3000/api` (Development).

All responses use `{ success: boolean, data?: ..., error?: string, code?: string }`.

---

## 1. Authentication & Google OAuth

| Method | Endpoint | Auth | Notes |
|---|---|---|---|
| `POST` | `/api/auth/register` | Public | Creates `CUSTOMER` account + wishlist; sets `claypresso_auth_token` HttpOnly cookie |
| `POST` | `/api/auth/login` | Public | Rate-limited (`10/min/IP`); returns `{ user, token }` and sets cookie |
| `GET` | `/api/auth/me` | Auth | Returns current user from cookie or Bearer JWT |
| `PATCH` | `/api/auth/me` | Auth | Updates profile name/phone |
| `POST` | `/api/auth/logout` | Public | Clears auth cookie |
| `GET` | `/api/auth/google/status` | Public | Returns `{ webEnabled, mobileEnabled, clientId }` |
| `GET` | `/api/auth/google?redirect=...` | Public | Starts Google OAuth 2.0 Authorization Code flow for customers |
| `GET` | `/api/auth/google/callback` | Public | Verifies state + ID token via JWKS; always assigns `CUSTOMER` for new users |
| `POST` | `/api/auth/google/mobile` | Public | Rate-limited (`15/min/IP`); verifies ID token via JWKS; strictly allows DB `ADMIN` or `ADMIN_ALLOWED_EMAILS` |

---

## 2. Catalog, Settings & Media

| Method | Endpoint | Auth | Notes |
|---|---|---|---|
| `GET` | `/api/products` | Public | Filters by `category`, `collection` (`bestsellers`, `new-arrivals`, price brackets), `search`, `sort` |
| `GET` | `/api/products/[slug]` | Public | Single product detail |
| `GET` | `/api/categories` | Public | Returns active categories with `id` (slug), `dbId` (Prisma CUID), `name`, `slug`, `itemCount`, `coverImage` |
| `GET` | `/api/collections` | Public | Returns collection counts (`bestsellers`, `new-arrivals`, etc.) |
| `GET` | `/api/settings/public` | Public | `force-dynamic`; returns `upiId`, `upiPayeeName`, `whatsappNumber`, `operatingStatus`, `announcementText`, `freeShippingThreshold`, `standardShippingFee`, `razorpayEnabled` |
| `POST` | `/api/upload` | Auth | `ADMIN` required for `folder=products`; rate-limited (`20/min`), max `5 MB`, magic-byte verified. Persists to Postgres `MediaAsset` on Vercel |
| `GET` | `/api/media/[id]` | Public | Streams image bytes from `MediaAsset` with `Cache-Control: public, max-age=31536000, immutable` |

---

## 3. Orders, Payments & Tracking

| Method | Endpoint | Auth | Notes |
|---|---|---|---|
| `POST` | `/api/checkout/validate` | Public | Server-side cart, integer quantity, discount, and shipping validation |
| `GET` | `/api/orders` | Auth | Lists authenticated customer's orders |
| `POST` | `/api/orders` | Auth | **Account required** (no guest checkout); creates order with server-computed totals (`₹60`, free `₹500+`) |
| `POST` | `/api/orders/track` | Public | Rate-limited; requires order number + matching email or exact last-10-digit phone number |
| `POST` | `/api/payments/create-session` | Auth (Owner/Admin) | Initializes Razorpay order when live keys are set |
| `POST` | `/api/payments/verify` | Auth (Owner/Admin) | Verifies HMAC-SHA256 signature; mock tokens rejected in production |
| `POST` | `/api/payments/webhook` | HMAC | Idempotent Razorpay webhook receiver (`WebhookEvent` table) |

---

## 4. Custom Commissions

| Method | Endpoint | Auth | Notes |
|---|---|---|---|
| `POST` | `/api/custom/orders` | Auth | **Account required**; creates bespoke request |
| `GET` | `/api/custom/orders/[reference]` | Auth (Owner/Admin) | Fetches request & quote details |
| `POST` | `/api/custom/orders/[reference]/approve` | Auth (Owner/Admin) | Accepts quote |

---

## 5. Admin & Seller App Endpoints

All `/api/admin/*` routes require an authenticated `ADMIN` cookie or `Authorization: Bearer <jwt>` header (except `GET /api/admin/setup` status check).

- `GET/POST /api/admin/setup` — Owner setup status & initial/passcode-gated onboarding
- `GET /api/admin/dashboard` — Revenue, order counts, low-stock warnings
- `GET/POST /api/admin/products` — Catalog list (includes `badges`, supports `?category=<slug>&search=...`) & product creation
- `GET/PUT/DELETE /api/admin/products/[id]` — Product detail, edit (including `badges` for `bestseller`/`new` & images), delete/archive
- `PATCH /api/admin/inventory/adjust` — Stock adjustments
- `GET /api/admin/orders` & `GET/PATCH /api/admin/orders/[id]` — Order fulfillment; setting `paymentStatus: 'PAID'` atomically deducts stock, records `DIRECT_UPI` payment, and advances `PENDING` → `PROCESSING`
- `GET/POST /api/admin/settings` — Upserts `SiteSetting` keys (including `upi_id`, `upi_payee_name`, `whatsapp_number`)
- `GET/POST /api/admin/discounts`, `GET/PATCH /api/admin/reviews/[id]`, `GET/POST /api/admin/team`, `GET/PATCH /api/admin/account`
