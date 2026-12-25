import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { requireAdminUser, logAdminAudit } from '@/lib/auth';
import { apiSuccess, apiError } from '@/lib/response';

// Valid order status transitions map
const VALID_TRANSITIONS: Record<string, string[]> = {
  PENDING: ['PAID', 'PROCESSING', 'CANCELLED'],
  PAID: ['PROCESSING', 'IN_PRODUCTION', 'CANCELLED'],
  PROCESSING: ['IN_PRODUCTION', 'SHIPPED', 'CANCELLED'],
  IN_PRODUCTION: ['SHIPPED', 'CANCELLED'],
  SHIPPED: ['DELIVERED', 'CANCELLED'],
  DELIVERED: ['COMPLETED', 'REFUNDED'],
  COMPLETED: ['REFUNDED'],
  CANCELLED: [],
  REFUNDED: [],
};

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    await requireAdminUser(req);
    const { id } = await params;

    const order = await prisma.order.findFirst({
      where: {
        OR: [{ id }, { orderNumber: id }],
      },
      include: {
        items: true,
        payments: true,
        user: {
          select: { id: true, name: true, email: true, phone: true, createdAt: true },
        },
      },
    });

    if (!order) {
      return apiError('Order not found', 404);
    }

    const shippingAddress = JSON.parse(order.shippingAddress || '{}');

    return apiSuccess({
      ...order,
      shippingAddress,
    });
  } catch (err: any) {
    if (err.message === 'UNAUTHORIZED_ADMIN') {
      return apiError('Admin authorization required', 403, 'FORBIDDEN');
    }
    return apiError('Failed to fetch order', 500);
  }
}

export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  try {
    const admin = await requireAdminUser(req);
    const { id } = await params;
    const body = await req.json();
    const { orderStatus, paymentStatus, notes, courier, trackingNumber } = body;

    const currentOrder = await prisma.order.findFirst({
      where: { OR: [{ id }, { orderNumber: id }] },
      include: { items: true },
    });

    if (!currentOrder) {
      return apiError('Order not found', 404);
    }

    // Validate order status transition if changing
    if (orderStatus && orderStatus !== currentOrder.orderStatus) {
      const allowed = VALID_TRANSITIONS[currentOrder.orderStatus] || [];
      if (!allowed.includes(orderStatus)) {
        return apiError(
          `Invalid status transition from "${currentOrder.orderStatus}" to "${orderStatus}".`,
          400,
          'INVALID_STATUS_TRANSITION'
        );
      }
    }

    // If order is marked CANCELLED or REFUNDED, restore inventory if needed
    if (
      orderStatus === 'CANCELLED' &&
      currentOrder.orderStatus !== 'CANCELLED' &&
      currentOrder.paymentStatus === 'PAID'
    ) {
      for (const item of currentOrder.items) {
        if (item.variantId) {
          await prisma.productVariant.update({
            where: { id: item.variantId },
            data: { stock: { increment: item.quantity } },
          });
        }
        if (item.productId) {
          await prisma.product.update({
            where: { id: item.productId },
            data: { stock: { increment: item.quantity } },
          });
        }
      }
    }

    const markingPaidNow =
      paymentStatus === 'PAID' && currentOrder.paymentStatus !== 'PAID';

    // Determine effective orderStatus: auto-advance PENDING -> PROCESSING on Mark Paid
    const nextOrderStatus =
      orderStatus || (markingPaidNow && currentOrder.orderStatus === 'PENDING' ? 'PROCESSING' : undefined);

    // Prepare fulfillment updates
    const { generateTrackingUrl } = await import('@/lib/shipping');
    const { notificationService } = await import('@/lib/notifications');

    let trackingUrl = currentOrder.trackingUrl;
    if (trackingNumber && courier) {
      trackingUrl = generateTrackingUrl(courier, trackingNumber);
    }

    const updated = await prisma.$transaction(async (tx) => {
      // If marking a Direct UPI order PAID for the first time, atomically deduct stock
      if (markingPaidNow) {
        for (const item of currentOrder.items) {
          if (item.variantId) {
            const variant = await tx.productVariant.findUnique({ where: { id: item.variantId } });
            if (variant) {
              await tx.productVariant.update({
                where: { id: item.variantId },
                data: { stock: Math.max(0, variant.stock - item.quantity) },
              });
            }
          }
          if (item.productId) {
            const product = await tx.product.findUnique({ where: { id: item.productId } });
            if (product) {
              const nextStock = Math.max(0, product.stock - item.quantity);
              const nextStatus =
                nextStock <= 0 ? 'OUT_OF_STOCK' : nextStock <= 3 ? 'LOW_STOCK' : 'IN_STOCK';
              await tx.product.update({
                where: { id: item.productId },
                data: { stock: nextStock, status: nextStatus },
              });
            }
          }
        }

        const existingPayment = await tx.payment.findFirst({
          where: { orderId: currentOrder.id },
          orderBy: { createdAt: 'desc' },
        });
        if (existingPayment) {
          await tx.payment.update({
            where: { id: existingPayment.id },
            data: {
              status: 'PAID',
              metadata: JSON.stringify({
                confirmedBy: admin.email,
                confirmedAt: new Date().toISOString(),
                method: 'DIRECT_UPI',
              }),
            },
          });
        } else {
          await tx.payment.create({
            data: {
              orderId: currentOrder.id,
              provider: 'DIRECT_UPI',
              amount: currentOrder.total,
              currency: 'INR',
              status: 'PAID',
              metadata: JSON.stringify({
                confirmedBy: admin.email,
                confirmedAt: new Date().toISOString(),
              }),
            },
          });
        }
      }

      return tx.order.update({
        where: { id: currentOrder.id },
        data: {
          orderStatus: nextOrderStatus,
          paymentStatus: paymentStatus || undefined,
          courier: courier || undefined,
          trackingNumber: trackingNumber || undefined,
          trackingUrl: trackingUrl || undefined,
          shippedAt:
            nextOrderStatus === 'SHIPPED' && !currentOrder.shippedAt ? new Date() : undefined,
          deliveredAt:
            nextOrderStatus === 'DELIVERED' && !currentOrder.deliveredAt ? new Date() : undefined,
        },
      });
    });

    if (markingPaidNow) {
      notificationService.notifyPaymentConfirmed(updated);
    }

    // If order just moved to SHIPPED, trigger shipment notification
    if (nextOrderStatus === 'SHIPPED' && (trackingNumber || currentOrder.trackingNumber)) {
      notificationService.notifyOrderShipped(updated, {
        courier: courier || currentOrder.courier || 'India Post',
        trackingNumber: trackingNumber || currentOrder.trackingNumber || '',
        trackingUrl: trackingUrl || undefined,
      });
    }

    // Write to audit log
    await logAdminAudit(admin, 'UPDATE_ORDER_STATUS', 'Order', currentOrder.id, {
      fromStatus: currentOrder.orderStatus,
      toStatus: nextOrderStatus || currentOrder.orderStatus,
      paymentStatus: paymentStatus || currentOrder.paymentStatus,
      courier,
      trackingNumber,
      notes,
    });

    return apiSuccess({
      success: true,
      order: updated,
      message: `Order #${updated.orderNumber} updated to ${updated.orderStatus}.`,
    });
  } catch (err: any) {
    if (err.message === 'UNAUTHORIZED_ADMIN') {
      return apiError('Admin authorization required', 403, 'FORBIDDEN');
    }
    return apiError(err.message || 'Failed to update order', 500);
  }
}
