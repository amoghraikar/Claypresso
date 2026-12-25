# Payment Processing (Direct UPI & Razorpay)

Claypresso currently runs **Direct UPI / QR** in production (₹0 transaction fees, zero KYC), with full **Razorpay** integration built and ready whenever live keys are added.

---

## 1. Direct UPI / QR Flow (Active Default)

Active automatically whenever `RAZORPAY_KEY_ID` and `RAZORPAY_KEY_SECRET` are not set.

1. **Owner Configuration**: Open the **Seller App → More → Store Settings** and save:
   - `upi_id` (e.g. `yourname@oksbi`)
   - `upi_payee_name` (defaults to `Claypresso`)
   - `whatsapp_number` (optional, with `91` country code)
2. **Checkout (`/checkout`)**: Shows clean **Direct UPI Payment (Zero Fees)** messaging, creates a real `PENDING` order in PostgreSQL, clears the cart, and redirects to `/order-confirmation/[orderId]`.
3. **Order Confirmation (`/order-confirmation/[orderId]`)**:
   - Fetches `/api/settings/public` (always fresh, `force-dynamic`).
   - Generates a **local scannable UPI QR code** with `qrcode` (no third-party tracking API).
   - Provides **Copy UPI ID**, copyable order reference note, **`Pay ₹XXX in UPI App`** deep link (`upi://pay?pa=...&pn=...&am=...&cu=INR&tn=...`), and optional **Send Screenshot on WhatsApp** button.
   - Syncs live order status from `/api/orders` on refresh.
4. **Owner Confirmation (Seller App)**:
   - Open **Orders**, tap the order, and tap **Confirm Payment Received (Mark Paid)**.
   - `PATCH /api/admin/orders/[id]` atomically deducts product/variant stock inside `prisma.$transaction`, marks payment `PAID` (`provider: 'DIRECT_UPI'`), and advances `PENDING` → `PROCESSING`.

---

## 2. Automated Razorpay Gateway (Ready When Keys Are Added)

When `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, and `RAZORPAY_WEBHOOK_SECRET` are set in Vercel:
- `GET /api/settings/public` returns `razorpayEnabled: true`.
- `/checkout` displays both **UPI** and **Credit/Debit Card** options and opens the official Razorpay checkout modal.
- `POST /api/payments/create-session` creates a server-side Razorpay order (auth + ownership verified).
- `POST /api/payments/verify` validates the HMAC-SHA256 signature using length-checked `crypto.timingSafeEqual` (mock tokens are rejected in production).
- `POST /api/payments/webhook` verifies `X-Razorpay-Signature` and deduplicates events via `WebhookEvent`.
