# Claypresso Seller App (`claypresso_owner_app`)

Dedicated **Flutter Android** management app for Claypresso studio owners — styled to match the website's warm clay palette (`#FFF6EE` ivory, `#F2E8DE` cream, `#F6D9C8` peach, `#E6A7A1` blush, `#3E2A1F` espresso, `#8D5A3C` warm brown) with `Fraunces` and `DM Sans` typography.

- **Package ID:** `com.claypresso.claypresso_owner`
- **Production Backend:** `https://claypressoblr.vercel.app`
- **Release APKs:**
  - `build/app/outputs/flutter-apk/Claypresso-Seller.apk` (64-bit `arm64-v8a`, ~19 MB — recommended for modern phones)
  - `build/app/outputs/flutter-apk/Claypresso-Seller-32bit.apk` (32-bit `armeabi-v7a`, ~16 MB)

---

## Features

- **Sign In / Private Studio Access**: Email/password sign-in, encrypted JWT storage (`flutter_secure_storage`), and optional **Continue with Google** (`google_sign_in` v7 — automatically hidden until Google OAuth is configured on Vercel).
- **Home Dashboard**: Studio overview stats and quick navigation.
- **Orders**:
  - Instant-open order detail sheet with shipping address, items, status, courier (`India Post`, `DTDC`, `Blue Dart`, `Delhivery`), and tracking number.
  - One-tap **Confirm Payment Received (Mark Paid)** button for Direct UPI orders (marks `PAID` + `PROCESSING` and atomically deducts stock).
- **Catalog & Stock**:
  - Search + horizontal category filter bar (`All`, `Keychain Charms`, `Charms`, `Mini Phone Charms`, `Magnets`, `Trays`, `Badges`, `Hair Pins`).
  - Real **Camera** and multi-**Gallery** photo upload (`POST /api/upload` → persisted in PostgreSQL `MediaAsset`).
  - Always-visible tappable **Category \*** pills with Retry fallback if offline.
  - **Highlight on Website** switches for **Bestseller** and **New Drop**, plus a 1-tap **★ Star** toggle right on each product card.
  - Optimistic `+ / -` stock adjustments.
- **Custom Orders**: View bespoke requests and submit price quotes.
- **More**:
  - **Store Settings**: Operating status, free shipping threshold, shipping fee, lead time, banner text, and **Direct UPI Payments** (**UPI ID**, **Payee Name**, **WhatsApp Number**).
  - Customers, Discounts, Reviews Moderation, Studio Team, and Owner Account.

---

## Performance Architecture

- **HTTP Keep-Alive**: Shared `http.Client()` in `lib/services/api_service.dart` reuses open TLS connections across taps.
- **Instant Tabs**: `HomeShell` uses `IndexedStack` so switching tabs never tears down or re-fetches screens.
- **Category Cache**: 5-minute in-memory cache in `ApiService.getCategories()`.
- **No Double-Opens**: `_sheetOpen` tap-guards prevent stacked sheets, and Product/Order sheets open immediately while loading full details in the background.
- **Optimistic UI**: Stock `+ / -` and **★ Bestseller** star update immediately and revert cleanly on API error.

---

## Commands

```bash
flutter analyze
flutter test

# Build optimized split APKs
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols

# Install onto USB-connected phone
adb install -r build/app/outputs/flutter-apk/Claypresso-Seller.apk
```
