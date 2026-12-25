# Testing & Quality Assurance Guide

Claypresso uses automated static checks, Vitest unit tests, Flutter analysis/tests, and GitHub Actions CI (`.github/workflows/ci.yml`).

---

## 1. Web Checks

```bash
npx tsc --noEmit     # TypeScript strict check
npm run lint         # ESLint / Next.js lint
npm test             # Vitest unit test suite (21 tests across 6 files)
npm run build        # Prisma generate + Next.js production build
```

### Vitest Unit Test Suites (`src/lib/__tests__/`)
- `auth.test.ts` — Password hashing and JWT signing/verification
- `googleOAuth.test.ts` — `isAllowedAdminEmail` and `safeRelativeRedirect`
- `payments.test.ts` — Razorpay signature & production mock-rejection checks
- `rateLimit.test.ts` — Sliding-window rate limiter & GC cleanup
- `storage.test.ts` — Magic-byte image validation & disallowed MIME/extension/S3 guards
- `validation.test.ts` — Zod schemas for auth, orders, discounts, and inventory

---

## 2. Flutter Seller App Checks

```bash
cd claypresso_owner_app
flutter analyze      # Static Dart analysis (0 issues)
flutter test         # Widget boot test
```

---

## 3. Manual Smoke Checklist

- **Storefront**: Homepage loads DB-only products/categories, favicon appears, mobile cards have no overlapping badges/prices.
- **Auth**: Customer email/password signup & login work; Google button stays hidden when unconfigured; `/checkout` and `/custom/request` require sign-in.
- **Direct UPI**: Place order → QR code, Copy UPI ID, `upi://pay` link, and WhatsApp button appear (once UPI ID is set in Seller App **More → Store Settings**).
- **Seller App**: Tabs switch instantly, rapid double-taps open only one sheet, Camera/Gallery photo upload saves to `/api/media/<id>`, category pills + filter bar work, **★ Star** / **New Drop** toggles sync to website, **Mark Paid** updates order status and deducts stock.
