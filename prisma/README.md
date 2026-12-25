# Prisma Database Management (`prisma/`)

Claypresso uses **Prisma 7.10.1** with **PostgreSQL** (`@prisma/adapter-pg`).

---

## Files

- `schema.prisma`: PostgreSQL models for users, categories, products (including `badges` for `bestseller`/`new`), orders, custom orders, reviews, wishlists, discounts, site settings, audit logs, webhook events, and persistent **`MediaAsset`** image storage.
- `seed.ts`: Seed script populating the 7 categories, default studio settings, and starter admin account.
- `../prisma.config.ts`: Prisma 7 CLI & datasource configuration (`DATABASE_URL` lives here, not in `schema.prisma`).

---

## Commands

```bash
# Re-generate Prisma Client TypeScript bindings
npx prisma generate

# Push schema updates directly to PostgreSQL
npx prisma db push

# Execute the seed script
npm run db:seed

# Open Prisma Studio GUI in browser
npx prisma studio
```
