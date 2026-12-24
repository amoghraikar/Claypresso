'use client';

import React, { useState, useEffect } from 'react';
import Link from 'next/link';
import {
  ShoppingBag,
  IndianRupee,
  Clock,
  Sparkles,
  AlertTriangle,
  PlusCircle,
  Layers,
  Tag,
  MessageSquare,
  Users,
  Settings,
  ArrowRight,
  KeyRound,
} from 'lucide-react';
import { apiClient } from '@/services/apiClient';
import styles from './dashboard.module.css';

const QUICK_ACTIONS = [
  {
    href: '/admin/products/new',
    title: 'Add a New Product',
    desc: 'Upload photos, set a price, and publish to your shop.',
    icon: <PlusCircle size={20} />,
    highlight: true,
  },
  {
    href: '/admin/orders',
    title: 'Manage & Ship Orders',
    desc: 'See new purchases, mark packed, and add tracking info.',
    icon: <ShoppingBag size={20} />,
  },
  {
    href: '/admin/custom-orders',
    title: 'Custom Requests',
    desc: 'View reference photos and send price quotes to buyers.',
    icon: <Sparkles size={20} />,
  },
  {
    href: '/admin/inventory',
    title: 'Update Stock Counts',
    desc: 'Change how many pieces are left with one tap.',
    icon: <Layers size={20} />,
  },
  {
    href: '/admin/discounts',
    title: 'Create Discount Coupons',
    desc: 'Make promo codes like WELCOME10 for sales or gifts.',
    icon: <Tag size={20} />,
  },
  {
    href: '/admin/reviews',
    title: 'Approve Customer Reviews',
    desc: 'Choose which reviews appear on your product pages.',
    icon: <MessageSquare size={20} />,
  },
  {
    href: '/admin/customers',
    title: 'View Your Customers',
    desc: 'See repeat buyers, contact info, and order history.',
    icon: <Users size={20} />,
  },
  {
    href: '/admin/settings#owner-account',
    title: 'My Login & Store Settings',
    desc: 'Change your email/password, add helpers, or edit shipping.',
    icon: <Settings size={20} />,
  },
];

export default function AdminDashboardPage() {
  const [data, setData] = useState<any>(null);
  const [recentOrders, setRecentOrders] = useState<any[]>([]);
  const [recentCustom, setRecentCustom] = useState<any[]>([]);
  const [isDefaultOwnerEmail, setIsDefaultOwnerEmail] = useState(false);
  const [ownerName, setOwnerName] = useState<string>('');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    async function loadDashboard() {
      try {
        const [dashRes, ordersRes, customRes, accountRes] = await Promise.all([
          apiClient.get<any>('/api/admin/dashboard'),
          apiClient.get<any>('/api/admin/orders'),
          apiClient.get<any>('/api/admin/custom-orders'),
          apiClient.get<any>('/api/admin/account'),
        ]);

        if (dashRes.success && dashRes.data) {
          setData(dashRes.data);
        }
        if (ordersRes.success && ordersRes.data) {
          setRecentOrders(ordersRes.data.slice(0, 6));
        }
        if (customRes.success && customRes.data) {
          setRecentCustom(customRes.data.slice(0, 4));
        }
        if (accountRes.success && accountRes.data) {
          setIsDefaultOwnerEmail(Boolean(accountRes.data.isDefaultEmail));
          setOwnerName(accountRes.data.name || '');
        }
      } catch (err) {
        console.error('Failed to load dashboard:', err);
      } finally {
        setLoading(false);
      }
    }

    loadDashboard();
  }, []);

  if (loading) {
    return (
      <div style={{ padding: '60px', textAlign: 'center', color: 'var(--color-text-secondary)' }}>
        Loading your Claypresso Studio...
      </div>
    );
  }

  const metrics = data?.metrics || {
    totalOrders: 0,
    totalRevenue: 0,
    pendingOrders: 0,
    pendingCustomRequests: 0,
    lowStockCount: 0,
  };

  const lowStockProducts = data?.lowStockProducts || [];

  return (
    <div className={styles.dashboardGrid}>
      {/* Friendly Personalize Login Banner if still using starter email */}
      {isDefaultOwnerEmail && (
        <div className={styles.starterBanner}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
            <div
              style={{
                width: 42,
                height: 42,
                borderRadius: '12px',
                background: 'rgba(235, 122, 102, 0.22)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                flexShrink: 0,
              }}
            >
              <KeyRound size={20} color="#F6D9C8" />
            </div>
            <div>
              <h2 className={styles.starterBannerTitle}>
                Make this studio yours in 30 seconds
              </h2>
              <p className={styles.starterBannerText}>
                You&apos;re using the starter login (<code>admin@claypresso.com</code>). Set your own email and password so only you can manage your shop.
              </p>
            </div>
          </div>
          <Link href="/admin/settings#owner-account" className={styles.starterBannerBtn}>
            <span>Personalize My Login</span>
            <ArrowRight size={15} />
          </Link>
        </div>
      )}

      {/* Owner Quick Actions Hub — plain-English cards for everything the owner can do */}
      <section className={styles.quickActionsSection} aria-label="Quick Actions">
        <div className={styles.quickActionsHeader}>
          <div>
            <h2 className={styles.quickActionsHeading}>
              {ownerName ? `Hi ${ownerName.split(' ')[0]} — what would you like to do today?` : 'What would you like to do today?'}
            </h2>
            <p className={styles.quickActionsSub}>
              Tap any card below to manage your shop. No coding or special links needed.
            </p>
          </div>
        </div>

        <div className={styles.quickActionsGrid}>
          {QUICK_ACTIONS.map((action) => (
            <Link key={action.href} href={action.href} className={styles.quickActionCard}>
              <div
                className={`${styles.quickActionIcon} ${
                  action.highlight ? styles.quickActionIconHighlight : ''
                }`}
              >
                {action.icon}
              </div>
              <div>
                <div className={styles.quickActionTitle}>{action.title}</div>
                <div className={styles.quickActionDesc}>{action.desc}</div>
              </div>
            </Link>
          ))}
        </div>
      </section>

      {/* 5 PRIMARY METRICS CARDS */}
      <div className={styles.metricsGrid}>
        <div className={styles.metricCard}>
          <div className={styles.metricHeader}>
            <span className={styles.metricLabel}>Total Orders</span>
            <ShoppingBag size={18} className={styles.metricIcon} />
          </div>
          <div className={styles.metricValue}>{metrics.totalOrders}</div>
          <div className={styles.metricSubtext}>Lifetime store orders</div>
        </div>

        <div className={styles.metricCard}>
          <div className={styles.metricHeader}>
            <span className={styles.metricLabel}>Gross Revenue</span>
            <IndianRupee size={18} className={styles.metricIcon} />
          </div>
          <div className={styles.metricValue}>₹{metrics.totalRevenue}</div>
          <div className={styles.metricSubtext}>Paid transactions</div>
        </div>

        <div className={styles.metricCard}>
          <div className={styles.metricHeader}>
            <span className={styles.metricLabel}>Pending Action</span>
            <Clock size={18} className={styles.metricIcon} />
          </div>
          <div className={styles.metricValue}>{metrics.pendingOrders}</div>
          <div className={styles.metricSubtext}>Awaiting studio fulfillment</div>
        </div>

        <div className={styles.metricCard}>
          <div className={styles.metricHeader}>
            <span className={styles.metricLabel}>Custom Requests</span>
            <Sparkles size={18} className={styles.metricIcon} />
          </div>
          <div className={styles.metricValue}>{metrics.pendingCustomRequests}</div>
          <div className={styles.metricSubtext}>Inquiries requiring quotes</div>
        </div>

        <div className={styles.metricCard}>
          <div className={styles.metricHeader}>
            <span className={styles.metricLabel}>Low Stock Alert</span>
            <AlertTriangle size={18} className={styles.metricIcon} />
          </div>
          <div className={styles.metricValue}>{metrics.lowStockCount}</div>
          <div className={styles.metricSubtext}>Items below threshold</div>
        </div>
      </div>

      {/* TWO-COLUMN SECTION: RECENT ORDERS & ATTENTION PANELS */}
      <div className={styles.splitSection}>
        {/* RECENT ORDERS PANEL */}
        <div className={styles.panelCard}>
          <div className={styles.panelHeader}>
            <h2 className={styles.panelTitle}>Recent Orders</h2>
            <Link href="/admin/orders" className={styles.viewAllLink}>
              View all orders ({recentOrders.length}) →
            </Link>
          </div>

          {recentOrders.length === 0 ? (
            <p style={{ color: 'var(--color-text-secondary)', fontSize: '14px', margin: '20px 0' }}>
              No orders placed yet.
            </p>
          ) : (
            <div className={styles.tableWrapper}>
              <table className={styles.adminTable}>
                <thead>
                  <tr>
                    <th>Order</th>
                    <th>Customer</th>
                    <th>Items</th>
                    <th>Total</th>
                    <th>Payment</th>
                    <th>Status</th>
                    <th>Action</th>
                  </tr>
                </thead>
                <tbody>
                  {recentOrders.map((o) => (
                    <tr key={o.id}>
                      <td>
                        <strong>#{o.orderNumber}</strong>
                      </td>
                      <td>
                        <div>{o.customerName}</div>
                        <div style={{ fontSize: '11px', color: 'var(--color-text-muted)' }}>
                          {o.customerEmail}
                        </div>
                      </td>
                      <td>{o.items?.length || 1}</td>
                      <td>
                        <strong>₹{o.total}</strong>
                      </td>
                      <td>
                        <span
                          className={`${styles.statusPill} ${
                            o.paymentStatus === 'PAID' ? styles.statusPaid : styles.statusUnpaid
                          }`}
                        >
                          {o.paymentStatus}
                        </span>
                      </td>
                      <td>
                        <span
                          className={`${styles.statusPill} ${
                            o.orderStatus === 'PROCESSING' || o.orderStatus === 'IN_PRODUCTION'
                              ? styles.statusProcessing
                              : o.orderStatus === 'SHIPPED'
                              ? styles.statusShipped
                              : styles.statusPending
                          }`}
                        >
                          {o.orderStatus}
                        </span>
                      </td>
                      <td>
                        <Link
                          href={`/admin/orders/${o.id}`}
                          className={styles.actionBtnSmall}
                          style={{ padding: '3px 8px', fontSize: '11px' }}
                        >
                          View ↗
                        </Link>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>

        {/* RIGHT COLUMN: LOW STOCK & CUSTOM REQUESTS */}
        <div style={{ display: 'flex', flexDirection: 'column', gap: 24 }}>
          {/* LOW STOCK ATTENTION */}
          <div className={styles.panelCard}>
            <div className={styles.panelHeader}>
              <h2 className={styles.panelTitle}>Low Stock Products</h2>
              <Link href="/admin/inventory" className={styles.viewAllLink}>
                Manage stock →
              </Link>
            </div>

            {lowStockProducts.length === 0 ? (
              <p style={{ color: 'var(--color-text-secondary)', fontSize: '13px' }}>
                Inventory looks healthy across all products.
              </p>
            ) : (
              <div className={styles.attentionList}>
                {lowStockProducts.slice(0, 4).map((p: any) => (
                  <div key={p.id} className={styles.attentionItem}>
                    <div className={styles.attentionLeft}>
                      <span className={styles.stockAlertBadge}>
                        {p.stock === 0 ? 'Out of Stock' : `${p.stock} left`}
                      </span>
                      <div>
                        <div style={{ fontWeight: 600, fontSize: '13px' }}>{p.name}</div>
                      </div>
                    </div>
                    <Link href="/admin/inventory" className={styles.actionBtnSmall}>
                      Adjust
                    </Link>
                  </div>
                ))}
              </div>
            )}
          </div>

          {/* CUSTOM REQUESTS ATTENTION */}
          <div className={styles.panelCard}>
            <div className={styles.panelHeader}>
              <h2 className={styles.panelTitle}>Custom Requests</h2>
              <Link href="/admin/custom-orders" className={styles.viewAllLink}>
                All requests →
              </Link>
            </div>

            {recentCustom.length === 0 ? (
              <p style={{ color: 'var(--color-text-secondary)', fontSize: '13px' }}>
                No custom commission requests yet.
              </p>
            ) : (
              <div className={styles.attentionList}>
                {recentCustom.map((c: any) => (
                  <div key={c.id} className={styles.attentionItem}>
                    <div>
                      <div style={{ fontWeight: 600, fontSize: '13px' }}>
                        {c.referenceNumber} — {c.name}
                      </div>
                      <div style={{ fontSize: '11px', color: 'var(--color-text-muted)' }}>
                        {c.category} • Qty: {c.quantity}
                      </div>
                    </div>
                    <Link href={`/admin/custom-orders/${c.id}`} className={styles.actionBtnSmall}>
                      Review
                    </Link>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
