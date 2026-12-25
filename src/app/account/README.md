# Customer Account Routes (`src/app/account/`)

Customer authentication, profile, wishlist, and order history experience.

---

## Routes

- `/account`: Customer dashboard hydrated from `/api/auth/me` showing DB-backed recent orders, wishlist, and profile editor.
- `/account/login`: Email/password sign-in (`AuthCard`) issuing the `claypresso_auth_token` cookie. Shows **Continue with Google** automatically only when Google OAuth is configured.
- `/account/register`: Customer-only registration form (always assigns `role: 'CUSTOMER'`).
- `/account/orders/[orderId]`: Detailed order view with timeline, status pill, Delivery Address / Payment Method card, and **View UPI QR / Payment Details →** link for pending orders.

---

## Architecture Note

Guest checkout and guest custom requests are disabled — customers must sign in or create an account before placing an order or submitting a custom commission. Zero admin links appear on customer account pages.
