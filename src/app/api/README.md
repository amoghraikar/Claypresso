# Next.js API Route Handlers (`src/app/api/`)

This directory contains all backend API route handlers powering the Claypresso client, customer portal, and admin dashboard.

---

## Route Map

```text
src/app/api/
├── admin/                      # Role-restricted admin & Seller App APIs
│   ├── account/                # Owner profile & password management
│   ├── custom-orders/          # Custom commission quotes & status updates
│   ├── customers/              # Customer profile records
│   ├── dashboard/              # High-level revenue & fulfillment metrics
│   ├── discounts/              # Coupon creation, rules, and usage caps
│   ├── inventory/              # Real-time stock level adjustments
│   ├── orders/                 # Fulfillment, courier dispatch, & Mark Paid stock deduction
│   ├── products/               # Product CRUD (including badges for bestseller/new)
│   ├── reviews/                # Customer review moderation queue
│   ├── settings/               # Studio rules & Direct UPI settings
│   ├── setup/                  # Owner onboarding & passcode-gated signup
│   └── team/                   # Invited studio team accounts
├── auth/                       # Authentication handlers
│   ├── google/                 # Optional Google OAuth (status, start, callback, mobile)
│   ├── login/                  # Rate-limited password verification & JWT issuance
│   ├── logout/                 # Cookie clearing
│   ├── me/                     # Current session profile & PATCH update
│   └── register/               # Customer-only registration
├── categories/                 # Active categories (includes dbId & slug)
├── checkout/validate/          # Server-side subtotal, discount, and shipping check
├── collections/                # Collection counts (bestsellers, new-arrivals, etc.)
├── custom/orders/              # Authenticated custom request intake & quote approval
├── media/[id]/                 # Streams persisted Postgres MediaAsset images (immutable cache)
├── orders/                     # Authenticated order placement, history, & rate-limited tracking
├── payments/                   # Optional Razorpay session, verify, & idempotent webhook
├── products/                   # Public catalog filtering, search, sorting, & detail
├── reviews/                    # Public product reviews & submission handler
├── settings/public/            # Force-dynamic public storefront & Direct UPI payment settings
├── upload/                     # Authenticated magic-byte verified image uploads
└── wishlist/                   # Customer wishlist synchronization
```

For complete request and response schema definitions, see the [REST API Reference](../../../docs/API.md).
