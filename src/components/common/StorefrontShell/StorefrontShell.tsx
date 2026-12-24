'use client';

import React from 'react';
import { usePathname } from 'next/navigation';
import { Header } from '@/components/common/Header/Header';
import { Footer } from '@/components/common/Footer/Footer';
import { CartDrawer } from '@/components/common/CartDrawer/CartDrawer';

/**
 * Renders the customer-facing storefront chrome (Header, Footer, CartDrawer)
 * only on public shopping routes. Admin/operations routes (/admin/*) render standalone
 * without the storefront navigation bar (Shop, 3D Orbit, New, Bestsellers, Custom, About).
 */
export function StorefrontShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const isAdminRoute = pathname?.startsWith('/admin');

  if (isAdminRoute) {
    return <main id="main-content">{children}</main>;
  }

  return (
    <>
      <a
        href="#main-content"
        className="sr-only"
        style={{
          position: 'absolute',
          top: '10px',
          left: '10px',
          background: 'var(--color-espresso)',
          color: 'var(--color-ivory)',
          padding: '8px 16px',
          zIndex: 99999,
        }}
      >
        Skip to main content
      </a>
      <Header />
      <main id="main-content">{children}</main>
      <Footer />
      <CartDrawer />
    </>
  );
}
