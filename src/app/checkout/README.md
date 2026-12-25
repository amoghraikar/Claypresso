# Checkout Page Route (`src/app/checkout/`)

The streamlined, single-page domestic checkout experience for Claypresso.

---

## Features

- **Account-Required Checkout**: Guest checkout is disabled; customers sign in or register first (`/account/login?redirect=/checkout`) while keeping their bag intact.
- **Indian Domestic Validation**: Enforces valid 6-digit Indian pincodes, recognized Indian state selections, and India as the country.
- **Coupon Code Engine**: Real-time validation against `/api/checkout/validate` applying percentage or flat rupee discounts.
- **Direct UPI / QR Payments (Default)**: Fetches `/api/settings/public`, creates a real `PENDING` order, and redirects to `/order-confirmation/[orderId]` showing a locally generated scannable UPI QR code, Copy UPI ID, `upi://pay` deep link, and optional WhatsApp screenshot button.
- **Optional Razorpay Gateway**: Automatically activates UPI + Card checkout modal whenever `RAZORPAY_KEY_ID` and `RAZORPAY_KEY_SECRET` are configured on Vercel.
