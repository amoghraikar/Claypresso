# Claypresso Database Schema

Claypresso uses **Prisma 7.10.1** with **PostgreSQL** (`@prisma/adapter-pg`), configured via `prisma.config.ts` and `prisma/schema.prisma` (note: Prisma 7 moves `url` out of `schema.prisma` into `prisma.config.ts`).

---

## Runtime Connection (`src/lib/prisma.ts`)

- Uses a lazy `Proxy` around a singleton `PrismaClient` backed by `PrismaPg`.
- Prefers `DATABASE_URL_POOLED` over `DATABASE_URL`.
- Caps the pool at `max: 5` and **always** caches on `globalThis` (dev & prod) to prevent `P2037` connection exhaustion.

---

## Models (`prisma/schema.prisma`)

1. **`User`**: `id`, `email` (unique), `passwordHash`, `role` (`CUSTOMER` | `ADMIN`), `name`, `phone`.
2. **`Category`**: `id`, `name` (unique), `slug` (unique), `description`, `image`, `active`, `sortOrder`.
3. **`Product`**: `id`, `name`, `slug` (unique), `description`, `categoryId`, `collection`, `price`, `originalPrice`, `productionType`, `productionTime`, `stock`, `status`, **`badges`** (comma-separated, e.g. `bestseller,new`).
4. **`ProductImage` & `ProductVariant` & `Inventory`**: Ordered photo URLs (e.g. `/api/media/<id>`), variant options, and stock thresholds.
5. **`Order`, `OrderItem`, `Payment`**: Order lifecycle (`PENDING` → `PROCESSING` → `IN_PRODUCTION` → `SHIPPED` → `DELIVERED` → `COMPLETED` / `CANCELLED`), item snapshots, courier/tracking, and payment records (`DIRECT_UPI` or `RAZORPAY`).
6. **`CustomOrder` & `CustomQuote`**: Bespoke requests and quoted pricing/days.
7. **`Review`, `Wishlist`, `WishlistItem`**: Reviews with moderation status and saved customer wishlists.
8. **`Discount` & `SiteSetting`**: Promo codes and key-value studio settings (including `upi_id`, `upi_payee_name`, `whatsapp_number`, `free_shipping_threshold`, `standard_shipping_rate`, `operating_status`, `announcement_text`).
9. **`AuditLog` & `WebhookEvent`**: Admin action audit trail and webhook idempotency keys.
10. **`MediaAsset`**: Persistent serverless-safe image storage (`id`, `filename`, `folder`, `mimeType`, `size`, `data: Bytes`, `createdAt`) served by `GET /api/media/[id]`.

---

## Commands

```bash
npx prisma generate
npx prisma db push
npx prisma db seed
npx prisma studio
```
