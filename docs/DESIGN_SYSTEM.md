# Claypresso Design System & Visual Tokens

Shared across both the Next.js storefront (`src/styles/tokens.css`, `src/styles/globals.css`) and the Flutter Seller App (`claypresso_owner_app/lib/theme.dart`).

---

## 1. Color Palette

```css
--color-espresso:    #3E2A1F; /* Primary typography, buttons, active tabs */
--color-warm-brown:  #8D5A3C; /* Brand accents, links, focus borders */
--color-blush:       #E6A7A1; /* Soft clay highlight & stickers */
--color-peach:       #F6D9C8; /* Secondary tint & washi tape */
--color-ivory:       #FFF6EE; /* Primary background canvas */
--color-cream:       #F2E8DE; /* Secondary card surface */
--color-light-taupe: #D8C9BC; /* Hairline borders & muted indicators */
--color-muted-brown: #6F5749; /* Secondary body text */
```

---

## 2. Spacing Scale (`src/styles/tokens.css`)

```css
--space-1:   4px;
--space-2:   8px;
--space-3:  12px;
--space-4:  16px;
--space-5:  20px;
--space-6:  24px;
--space-7:  28px;
--space-8:  32px;
--space-10: 40px;
--space-12: 48px;
--space-14: 56px;
--space-16: 64px;
--space-20: 80px;
--space-24: 96px;
--space-30: 120px;
--space-40: 160px;
```

> Keep `--space-5`, `--space-7`, and `--space-14` defined — they are referenced across checkout, order details, order confirmation, cart, shop, FAQ, and shipping CSS modules.

---

## 3. Typography

- **Display (`--font-display`)**: `Fraunces` (editorial serif headings)
- **Body (`--font-body`)**: `DM Sans` (clean readable body & UI labels)

---

## 4. Radii & Visual Motifs

- Rounded tactile surfaces (`--radius-md: 14px`, `--radius-lg: 20px`, `--radius-xl: 28px`, `--radius-pill: 999px`)
- Claymorphic dual shadows, washi-tape accents, polaroid frames, and dashed rubber stamp seals.
- **No custom cursor**: Uses standard native cursors on desktop and mobile.
