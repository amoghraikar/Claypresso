# Authentication & Session Management

Claypresso uses stateless **HS256 JWTs (`jose`)** with **`bcryptjs`** password hashing, plus optional **Google OAuth 2.0**.

---

## 1. Account Rules

- **Mandatory Accounts for Orders & Custom Requests**: Guest checkout and guest custom commission requests are disabled. `/checkout` and `/custom/request` prompt users to sign in or register while preserving cart state via `?redirect=`.
- **No Self-Service Admin Creation**: Customer sign-up (`POST /api/auth/register`) and website Google OAuth (`forAdmin: false`) always assign `role: 'CUSTOMER'`.
- **Storefront Isolation**: Customer header, footer, account page, and `AuthCard` contain zero admin portal links.

---

## 2. Token & Secret Handling

- **Signing Secret**: `AUTH_SECRET` (fails fast in production if unset).
- **Web Cookie**: `claypresso_auth_token` (`HttpOnly`, `SameSite=Lax`, `Secure` in production).
- **Seller App**: Uses `Authorization: Bearer <jwt>` stored in encrypted Android Keystore (`flutter_secure_storage`).
- **Session Hydration**: `/account`, `/checkout`, and `/custom/request` verify the active session from `GET /api/auth/me`.

---

## 3. Optional Google OAuth 2.0 (`src/lib/googleOAuth.ts`)

- Cryptographically verifies Google ID tokens against Google's official JWKS (`https://www.googleapis.com/oauth2/v3/certs`) checking `iss`, `aud`, and `email_verified === true`.
- **Auto-Hidden When Unconfigured**: `GET /api/auth/google/status` reports `{ webEnabled, mobileEnabled, clientId }`. While env vars are absent, both the website and Seller App hide the **Continue with Google** button and `OR` divider completely.
- **Website Flow**: `GET /api/auth/google` → CSRF `HttpOnly` state cookie → `GET /api/auth/google/callback` (`timingSafeEqual` state verification) → `CUSTOMER` account.
- **Seller App Flow**: `google_sign_in` v7 → `POST /api/auth/google/mobile` → strictly allows only existing DB `ADMIN` accounts or emails in `ADMIN_ALLOWED_EMAILS`.
