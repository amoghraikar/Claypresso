import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { checkRateLimit, getClientIp } from '@/lib/rateLimit';
import { apiSuccess, apiError } from '@/lib/response';

export async function POST(req: NextRequest) {
  try {
    const clientIp = getClientIp(req);
    const rateCheck = checkRateLimit(`track_${clientIp}`, { limit: 15, windowMs: 60_000 });
    if (!rateCheck.allowed) {
      return apiError('Too many tracking attempts. Please wait a minute and try again.', 429, 'RATE_LIMITED');
    }

    const body = await req.json();
    const { orderNumber, contact } = body;

    if (!orderNumber || !orderNumber.trim()) {
      return apiError('Order number is required.', 400);
    }
    if (!contact || !contact.trim()) {
      return apiError('Email or phone number is required.', 400);
    }

    const cleanOrderNumber = orderNumber.trim().toUpperCase();
    const cleanContact = contact.trim().toLowerCase();
    const cleanPhoneDigits = contact.replace(/\D/g, '');

    // Search database for matching order
    const order = await prisma.order.findFirst({
      where: {
        orderNumber: cleanOrderNumber,
      },
      include: {
        items: true,
      },
    });

    if (!order) {
      return apiError(
        "WE COULDN'T FIND THAT ORDER. Check the order number and email address or phone and try again.",
        404,
        'ORDER_NOT_FOUND'
      );
    }

    // Verify contact match server-side
    const dbEmail = order.customerEmail.toLowerCase();
    const dbPhoneDigits = order.customerPhone.replace(/\D/g, '');

    const emailMatches = dbEmail === cleanContact;
    // Require exact last-10-digit phone match (prevents substring brute-force guessing)
    const phoneMatches =
      cleanPhoneDigits.length >= 10 &&
      dbPhoneDigits.slice(-10) === cleanPhoneDigits.slice(-10);

    if (!emailMatches && !phoneMatches) {
      return apiError(
        "WE COULDN'T FIND THAT ORDER. Check the order number and email address or phone and try again.",
        404,
        'ORDER_NOT_FOUND'
      );
    }

    const sanitizedAddress = JSON.parse(order.shippingAddress || '{}');

    // Check if any items are made-to-order
    const hasMadeToOrder = order.items.some(
      (item) => item.productionTypeSnapshot === 'MADE_TO_ORDER'
    );

    return apiSuccess({
      id: order.id,
      orderNumber: order.orderNumber,
      createdAt: order.createdAt,
      orderStatus: order.orderStatus,
      paymentStatus: order.paymentStatus,
      paymentMethod: order.paymentMethod,
      courier: order.courier,
      trackingNumber: order.trackingNumber,
      trackingUrl: order.trackingUrl,
      shippedAt: order.shippedAt,
      deliveredAt: order.deliveredAt,
      customer: {
        fullName: order.customerName,
        email: order.customerEmail,
        phone: order.customerPhone,
      },
      shippingAddress: sanitizedAddress,
      subtotal: order.subtotal,
      shippingFee: order.shippingFee,
      discount: order.discount,
      total: order.total,
      items: order.items.map((item) => ({
        id: item.id,
        productId: item.productId,
        name: item.productNameSnapshot,
        price: item.priceSnapshot,
        quantity: item.quantity,
        subtotal: item.subtotal,
        image: item.imageSnapshot,
        selectedVariant: item.selectedVariantSnapshot ? { name: item.selectedVariantSnapshot } : null,
        productionType: item.productionTypeSnapshot,
      })),
      deliveryExpectation: {
        hasMadeToOrder,
        productionTimeNotice: hasMadeToOrder
          ? 'Studio handcrafting: 3–5 business days before dispatch'
          : undefined,
        shippingTransitNotice: 'Courier transit: ~4 days across India',
      },
    });
  } catch (error: any) {
    console.error('Error tracking order:', error);
    return apiError('Failed to track order', 500, 'SERVER_ERROR');
  }
}
