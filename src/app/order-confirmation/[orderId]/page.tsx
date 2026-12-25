'use client';

import React, { useState, useEffect } from 'react';
import Link from 'next/link';
import Image from 'next/image';
import { useParams } from 'next/navigation';
import QRCode from 'qrcode';
import {
  Sparkles,
  Truck,
  Clock,
  ArrowRight,
  PackageCheck,
  HelpCircle,
  Copy,
  Check,
  Smartphone,
  MessageCircle,
} from 'lucide-react';
import { orderService } from '@/services/orderService';
import { authService } from '@/services/authService';
import { apiClient } from '@/services/apiClient';
import { OrderPayload } from '@/types/order';
import { BUSINESS_RULES } from '@/types/product';
import styles from './confirmation.module.css';

interface PublicPaymentSettings {
  upiId: string;
  upiPayeeName: string;
  whatsappNumber: string;
  razorpayEnabled: boolean;
}

export default function OrderConfirmationPage() {
  const params = useParams();
  const orderId = params?.orderId as string;

  const [order, setOrder] = useState<OrderPayload | null>(null);
  const [isAuthenticated, setIsAuthenticated] = useState(false);
  const [loading, setLoading] = useState(true);
  const [paymentSettings, setPaymentSettings] = useState<PublicPaymentSettings>({
    upiId: '',
    upiPayeeName: 'Claypresso',
    whatsappNumber: '',
    razorpayEnabled: false,
  });
  const [qrDataUrl, setQrDataUrl] = useState<string | null>(null);
  const [copiedUpi, setCopiedUpi] = useState(false);
  const [copiedRef, setCopiedRef] = useState(false);

  useEffect(() => {
    let active = true;

    async function load() {
      setIsAuthenticated(authService.isAuthenticated());

      // Load public UPI payment settings
      try {
        const settingsRes = await fetch('/api/settings/public');
        if (settingsRes.ok) {
          const json = await settingsRes.json();
          if (active && json?.success && json.data) {
            setPaymentSettings({
              upiId: json.data.upiId || '',
              upiPayeeName: json.data.upiPayeeName || 'Claypresso',
              whatsappNumber: json.data.whatsappNumber || '',
              razorpayEnabled: Boolean(json.data.razorpayEnabled),
            });
          }
        }
      } catch {}

      if (orderId) {
        const localFound = orderService.getOrderById(orderId);
        if (localFound && active) {
          setOrder(localFound);
        }

        // Also check real server order so paymentStatus stays accurate on refresh
        try {
          const ordersRes = await apiClient.get<any[]>('/api/orders');
          if (active && ordersRes.success && Array.isArray(ordersRes.data)) {
            const dbOrder = ordersRes.data.find(
              (o) => o.id === orderId || o.orderNumber === orderId
            );
            if (dbOrder) {
              const addr =
                typeof dbOrder.shippingAddress === 'string'
                  ? JSON.parse(dbOrder.shippingAddress || '{}')
                  : dbOrder.shippingAddress || {};
              setOrder({
                id: dbOrder.id,
                orderNumber: dbOrder.orderNumber,
                createdAt: dbOrder.createdAt,
                customer: {
                  fullName: dbOrder.customerName,
                  email: dbOrder.customerEmail,
                  phone: dbOrder.customerPhone,
                },
                shippingAddress: {
                  fullName: addr.fullName || dbOrder.customerName,
                  phone: addr.phone || dbOrder.customerPhone,
                  addressLine1: addr.addressLine1 || '',
                  addressLine2: addr.addressLine2 || '',
                  city: addr.city || '',
                  state: addr.state || '',
                  pincode: addr.pincode || '',
                  country: 'India',
                },
                items: (dbOrder.items || []).map((it: any) => ({
                  id: it.id,
                  productId: it.productId || it.id,
                  productSlug: it.productSlug || '',
                  name: it.productNameSnapshot || it.name || 'Clay piece',
                  price: it.priceSnapshot ?? it.price ?? 0,
                  quantity: it.quantity || 1,
                  image: it.imageSnapshot || it.image || '/images/placeholder.png',
                  productionType: it.productionTypeSnapshot || 'READY_MADE',
                  productionTime:
                    it.productionTypeSnapshot === 'MADE_TO_ORDER'
                      ? 'Made to order'
                      : 'Ready to ship',
                })),
                subtotal: dbOrder.subtotal,
                shippingFee: dbOrder.shippingFee,
                discount: dbOrder.discount || 0,
                total: dbOrder.total,
                termsAgreed: true,
                paymentMethod: dbOrder.paymentMethod === 'CARD' ? 'CARD' : 'UPI',
                paymentStatus: (dbOrder.paymentStatus || 'PENDING').toLowerCase() as
                  | 'pending'
                  | 'paid'
                  | 'failed',
                orderStatus: (dbOrder.orderStatus || 'PENDING').toLowerCase() as any,
                deliveryExpectation: {
                  hasMadeToOrder: (dbOrder.items || []).some(
                    (it: any) => it.productionTypeSnapshot === 'MADE_TO_ORDER'
                  ),
                  shippingTransitNotice:
                    'Delivered within 5–7 business days via India Post / DTDC / Blue Dart.',
                  estimatedDescription:
                    'Dispatched from our Bangalore studio once payment is confirmed.',
                },
              });
            }
          }
        } catch {}
      }

      if (active) setLoading(false);
    }

    load();
    return () => {
      active = false;
    };
  }, [orderId]);

  const upiUri =
    order && paymentSettings.upiId
      ? `upi://pay?pa=${encodeURIComponent(paymentSettings.upiId)}&pn=${encodeURIComponent(
          paymentSettings.upiPayeeName || 'Claypresso'
        )}&am=${encodeURIComponent(String(order.total))}&cu=INR&tn=${encodeURIComponent(
          `Order ${order.orderNumber}`
        )}`
      : '';

  // Generate local scannable UPI QR code without any third-party tracking service
  useEffect(() => {
    if (!upiUri || !order || order.paymentStatus === 'paid') {
      setQrDataUrl(null);
      return;
    }
    let active = true;
    QRCode.toDataURL(upiUri, {
      width: 240,
      margin: 2,
      color: { dark: '#3E2A1F', light: '#FFFFFF' },
    })
      .then((url) => {
        if (active) setQrDataUrl(url);
      })
      .catch(() => {
        if (active) setQrDataUrl(null);
      });
    return () => {
      active = false;
    };
  }, [upiUri, order]);

  const copyText = async (text: string, type: 'upi' | 'ref') => {
    try {
      await navigator.clipboard.writeText(text);
      if (type === 'upi') {
        setCopiedUpi(true);
        setTimeout(() => setCopiedUpi(false), 2000);
      } else {
        setCopiedRef(true);
        setTimeout(() => setCopiedRef(false), 2000);
      }
    } catch {}
  };

  if (loading) {
    return (
      <div className={styles.confirmationPage}>
        <div className="container" style={{ textAlign: 'center', padding: '100px 0' }}>
          <p>Retrieving your order details...</p>
        </div>
      </div>
    );
  }

  if (!order) {
    return (
      <div className={styles.confirmationPage}>
        <div className="container">
          <div className={styles.confirmationCard} style={{ textAlign: 'center' }}>
            <div className={styles.iconWrapper} style={{ background: 'var(--color-cream)' }}>
              <HelpCircle size={32} color="var(--color-warm-brown)" />
            </div>
            <h1 className={styles.orderTitle} style={{ fontSize: '28px' }}>
              Order Not Found in Session
            </h1>
            <p className={styles.orderSubtitle} style={{ marginBottom: '24px' }}>
              We could not find an active order matching reference <strong>{orderId}</strong>. Sign in to your account to view all your placed orders.
            </p>
            <div className={styles.ctaRow}>
              <Link href="/account" className={styles.primaryCta}>
                VIEW MY ORDERS →
              </Link>
            </div>
          </div>
        </div>
      </div>
    );
  }

  const {
    orderNumber,
    createdAt,
    customer,
    shippingAddress,
    items,
    subtotal,
    shippingFee,
    total,
    paymentMethod,
    paymentStatus,
    deliveryExpectation,
  } = order;

  const isPaid = paymentStatus === 'paid';
  const formattedDate = new Date(createdAt).toLocaleDateString('en-IN', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  });

  const whatsappHref = paymentSettings.whatsappNumber
    ? `https://wa.me/${paymentSettings.whatsappNumber}?text=${encodeURIComponent(
        `Hi Claypresso! I just placed order #${orderNumber} for ₹${total}. Here is my UPI payment screenshot.`
      )}`
    : '';

  return (
    <div className={styles.confirmationPage}>
      <div className="container">
        <div className={styles.confirmationCard}>
          {/* Top Success Branding & Checkmark Motion */}
          <div className={styles.successHeader}>
            <div className={styles.iconWrapper} aria-hidden="true">
              <Sparkles size={16} className={styles.sparkleAccent} />
              <svg className={styles.checkmarkSvg} viewBox="0 0 24 24">
                <polyline points="20 6 9 17 4 12" className={styles.checkmarkPath} />
              </svg>
            </div>
            <h1 className={styles.orderTitle}>{isPaid ? "ORDER'S CONFIRMED." : "ORDER'S IN."}</h1>
            <p className={styles.orderSubtitle}>
              {isPaid
                ? 'Payment received! Your little Claypresso pieces are being packed with care.'
                : 'Complete your UPI payment below so our studio can start packing your order.'}
            </p>
          </div>

          {/* Direct UPI Payment Box (only when awaiting payment) */}
          {!isPaid && (
            <div
              style={{
                background: 'linear-gradient(180deg, #FFF6EE 0%, #F8EBE0 100%)',
                border: '1.5px solid var(--color-warm-brown)',
                borderRadius: '22px',
                padding: '22px 20px',
                marginBottom: '24px',
                textAlign: 'center',
              }}
            >
              <div
                style={{
                  display: 'inline-flex',
                  alignItems: 'center',
                  gap: 6,
                  padding: '4px 12px',
                  borderRadius: '999px',
                  background: '#FFFFFF',
                  border: '1px solid var(--color-border)',
                  fontSize: '11px',
                  fontWeight: 700,
                  letterSpacing: '0.06em',
                  color: 'var(--color-warm-brown)',
                  marginBottom: 10,
                }}
              >
                <Smartphone size={13} />
                <span>PAY VIA UPI • ₹{total}</span>
              </div>

              {paymentSettings.upiId ? (
                <>
                  {qrDataUrl && (
                    <div
                      style={{
                        display: 'inline-block',
                        padding: 10,
                        background: '#FFFFFF',
                        borderRadius: 16,
                        border: '1px solid var(--color-border)',
                        margin: '6px auto 12px',
                      }}
                    >
                      {/* eslint-disable-next-line @next/next/no-img-element */}
                      <img
                        src={qrDataUrl}
                        alt={`UPI QR code for order ${orderNumber}`}
                        width={200}
                        height={200}
                        style={{ display: 'block', borderRadius: 8 }}
                      />
                    </div>
                  )}

                  <p style={{ fontSize: '13.5px', color: 'var(--color-espresso)', margin: '4px 0 12px' }}>
                    Scan with <strong>GPay, PhonePe, Paytm, or BHIM</strong> — or pay to:
                  </p>

                  <div
                    style={{
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: 8,
                      flexWrap: 'wrap',
                      marginBottom: 14,
                    }}
                  >
                    <code
                      style={{
                        padding: '8px 14px',
                        borderRadius: '999px',
                        background: '#FFFFFF',
                        border: '1px solid var(--color-border)',
                        fontSize: '14px',
                        fontWeight: 700,
                        color: 'var(--color-espresso)',
                      }}
                    >
                      {paymentSettings.upiId}
                    </code>
                    <button
                      type="button"
                      onClick={() => copyText(paymentSettings.upiId, 'upi')}
                      style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: 5,
                        padding: '8px 14px',
                        borderRadius: '999px',
                        background: 'var(--color-espresso)',
                        color: 'var(--color-ivory)',
                        border: 'none',
                        fontSize: '12.5px',
                        fontWeight: 700,
                        cursor: 'pointer',
                      }}
                    >
                      {copiedUpi ? <Check size={14} /> : <Copy size={14} />}
                      <span>{copiedUpi ? 'Copied!' : 'Copy UPI ID'}</span>
                    </button>
                  </div>

                  <p style={{ fontSize: '12.5px', color: 'var(--color-text-secondary)', marginBottom: 14 }}>
                    Please add{' '}
                    <button
                      type="button"
                      onClick={() => copyText(orderNumber, 'ref')}
                      style={{
                        background: 'none',
                        border: 'none',
                        padding: 0,
                        fontWeight: 700,
                        color: 'var(--color-warm-brown)',
                        textDecoration: 'underline',
                        cursor: 'pointer',
                      }}
                    >
                      #{orderNumber} {copiedRef ? '(copied!)' : ''}
                    </button>{' '}
                    in the UPI payment note.
                  </p>

                  <div
                    style={{
                      display: 'flex',
                      flexWrap: 'wrap',
                      justifyContent: 'center',
                      gap: 10,
                    }}
                  >
                    <a
                      href={upiUri}
                      style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        gap: 8,
                        height: 44,
                        padding: '0 22px',
                        borderRadius: '999px',
                        background: 'var(--color-espresso)',
                        color: 'var(--color-ivory)',
                        fontSize: '13.5px',
                        fontWeight: 700,
                        textDecoration: 'none',
                      }}
                    >
                      <Smartphone size={16} />
                      <span>Pay ₹{total} in UPI App</span>
                    </a>

                    {whatsappHref && (
                      <a
                        href={whatsappHref}
                        target="_blank"
                        rel="noopener noreferrer"
                        style={{
                          display: 'inline-flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                          gap: 8,
                          height: 44,
                          padding: '0 20px',
                          borderRadius: '999px',
                          background: '#1F7A4D',
                          color: '#FFFFFF',
                          fontSize: '13.5px',
                          fontWeight: 700,
                          textDecoration: 'none',
                        }}
                      >
                        <MessageCircle size={16} />
                        <span>Send Screenshot on WhatsApp</span>
                      </a>
                    )}
                  </div>
                </>
              ) : (
                <p style={{ fontSize: '14px', color: 'var(--color-espresso)', lineHeight: 1.55, margin: '6px 0 0' }}>
                  Your order <strong>#{orderNumber}</strong> has been saved! Our Bangalore studio will share the UPI payment details with you on <strong>{customer.phone || customer.email}</strong> shortly.
                  {whatsappHref && (
                    <>
                      <br />
                      <a
                        href={whatsappHref}
                        target="_blank"
                        rel="noopener noreferrer"
                        style={{
                          display: 'inline-flex',
                          alignItems: 'center',
                          gap: 6,
                          marginTop: 12,
                          padding: '10px 20px',
                          borderRadius: '999px',
                          background: '#1F7A4D',
                          color: '#FFFFFF',
                          fontWeight: 700,
                          textDecoration: 'none',
                        }}
                      >
                        <MessageCircle size={16} />
                        <span>Message us on WhatsApp</span>
                      </a>
                    </>
                  )}
                </p>
              )}
            </div>
          )}

          {/* Reference & Date Banner */}
          <div className={styles.referenceBanner}>
            <div className={styles.refCol}>
              <span className={styles.refLabel}>Order Reference</span>
              <span className={styles.refValue}>#{orderNumber}</span>
            </div>
            <div className={styles.refCol}>
              <span className={styles.refLabel}>Order Date</span>
              <span className={styles.refValue}>{formattedDate}</span>
            </div>
            <div className={styles.refCol}>
              <span className={styles.refLabel}>Recipient</span>
              <span className={styles.refValue}>{customer.fullName}</span>
            </div>
          </div>

          {/* Delivery & Production Timeline Notice */}
          <div className={styles.timelineCard}>
            <div className={styles.timelineHeader}>
              <Truck size={18} color="var(--color-warm-brown)" />
              <span>Fulfillment &amp; Delivery Expectations</span>
            </div>

            {deliveryExpectation.hasMadeToOrder && deliveryExpectation.productionTimeNotice && (
              <div className={styles.timelineItem}>
                <Clock size={16} className={styles.timelineIcon} style={{ color: '#8c3b3b' }} />
                <div>
                  <strong>Handcrafting Period:</strong>{' '}
                  <span>{deliveryExpectation.productionTimeNotice}</span>
                </div>
              </div>
            )}

            <div className={styles.timelineItem}>
              <PackageCheck size={16} className={styles.timelineIcon} />
              <div>
                <strong>Shipping Transit:</strong>{' '}
                <span>{deliveryExpectation.shippingTransitNotice}</span>
              </div>
            </div>
          </div>

          {/* Purchased Items List */}
          <div className={styles.itemsSection}>
            <h2 className={styles.sectionHeading}>Items Ordered ({items.length})</h2>
            <div className={styles.itemList}>
              {items.map((item) => (
                <div key={item.id} className={styles.orderItemRow}>
                  <Image
                    src={item.image}
                    alt={item.name}
                    width={52}
                    height={52}
                    className={styles.itemThumb}
                  />
                  <div className={styles.itemInfo}>
                    <div className={styles.itemName}>{item.name}</div>
                    <div className={styles.itemMeta}>
                      Qty: {item.quantity}
                      {item.selectedVariant ? ` • ${item.selectedVariant.name}` : ''}
                      {item.productionType === 'MADE_TO_ORDER' ? ' • Made to order' : ' • In stock'}
                    </div>
                  </div>
                  <div className={styles.itemPrice}>
                    {BUSINESS_RULES.currency}{item.price * item.quantity}
                  </div>
                </div>
              ))}
            </div>
          </div>

          {/* Two-Column Shipping & Payment Information */}
          <div className={styles.metaGrid}>
            <div>
              <div className={styles.metaColTitle}>Delivery Address</div>
              <p className={styles.metaText}>
                <strong>{shippingAddress.fullName}</strong>
                <br />
                {shippingAddress.addressLine1}
                {shippingAddress.addressLine2 ? `, ${shippingAddress.addressLine2}` : ''}
                <br />
                {shippingAddress.city}, {shippingAddress.state} — {shippingAddress.pincode}
                <br />
                India
                <br />
                Phone: {shippingAddress.phone}
              </p>
            </div>

            <div>
              <div className={styles.metaColTitle}>Payment Method</div>
              <p className={styles.metaText}>
                <strong>{paymentMethod === 'UPI' ? 'Direct UPI' : 'Card'}</strong>
                <br />
                Status:{' '}
                <span
                  style={{
                    display: 'inline-block',
                    padding: '1px 8px',
                    borderRadius: 'var(--radius-pill)',
                    fontSize: '11px',
                    fontWeight: 700,
                    textTransform: 'uppercase',
                    background: isPaid ? 'var(--color-success-bg)' : 'var(--color-warning-bg)',
                    color: isPaid ? 'var(--color-success)' : 'var(--color-warning)',
                  }}
                >
                  {isPaid ? 'Paid' : 'Awaiting Payment Confirmation'}
                </span>
                <br />
                <span style={{ fontSize: '12px', color: 'var(--color-text-secondary)', display: 'block', marginTop: 4 }}>
                  {isPaid
                    ? 'Dispatched from Bangalore Studio'
                    : 'Your order is confirmed once we verify your UPI payment.'}
                </span>
              </p>
            </div>
          </div>

          {/* Pricing Breakdown */}
          <div className={styles.totalsBox}>
            <div className={styles.totalsRow}>
              <span>Subtotal</span>
              <strong>{BUSINESS_RULES.currency}{subtotal}</strong>
            </div>
            <div className={styles.totalsRow}>
              <span>Shipping across India</span>
              <span>{shippingFee === 0 ? 'FREE' : `${BUSINESS_RULES.currency}${shippingFee}`}</span>
            </div>
            <div className={styles.grandTotalRow}>
              <span className={styles.grandTotalLabel}>{isPaid ? 'Total Paid' : 'Amount Payable'}</span>
              <span className={styles.grandTotalAmount}>
                {BUSINESS_RULES.currency}{total}
              </span>
            </div>
          </div>

          {/* Bottom CTAs */}
          <div className={styles.ctaRow}>
            <div className={styles.buttonGroup}>
              {isAuthenticated ? (
                <Link href={`/account/orders/${order.id}`} className={styles.primaryCta}>
                  <span>VIEW ORDER DETAILS</span>
                  <ArrowRight size={16} />
                </Link>
              ) : (
                <Link
                  href={`/track-order?order=${encodeURIComponent(orderNumber)}&contact=${encodeURIComponent(customer.email || customer.phone || '')}`}
                  className={styles.primaryCta}
                >
                  <span>TRACK YOUR ORDER</span>
                  <ArrowRight size={16} />
                </Link>
              )}

              <Link href="/shop" className={styles.secondaryCta}>
                <span>CONTINUE SHOPPING</span>
              </Link>
            </div>

            <p className={styles.secondaryNote}>
              Have questions regarding your order? Reach out anytime at hello@claypresso.com or DM on Instagram @claypresso.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}
