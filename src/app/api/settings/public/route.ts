import { prisma } from '@/lib/prisma';
import { apiSuccess } from '@/lib/response';

export const dynamic = 'force-dynamic';

/**
 * GET /api/settings/public
 * Returns non-sensitive storefront & Direct UPI payment settings for checkout.
 */
export async function GET() {
  const razorpayEnabled = Boolean(
    process.env.RAZORPAY_KEY_ID?.trim() && process.env.RAZORPAY_KEY_SECRET?.trim()
  );

  try {
    const rows = await prisma.siteSetting.findMany({
      where: {
        key: {
          in: [
            'upi_id',
            'upi_payee_name',
            'whatsapp_number',
            'operating_status',
            'announcement_text',
            'free_shipping_threshold',
            'standard_shipping_rate',
            'standard_shipping_fee',
          ],
        },
      },
    });

    const map: Record<string, string> = {};
    for (const row of rows) {
      map[row.key] = row.value;
    }

    return apiSuccess({
      upiId: (map.upi_id || '').trim(),
      upiPayeeName: (map.upi_payee_name || 'Claypresso').trim(),
      whatsappNumber: (map.whatsapp_number || '').replace(/[^\d]/g, ''),
      operatingStatus: map.operating_status || 'ACCEPTING_ORDERS',
      announcementText: map.announcement_text || '',
      freeShippingThreshold: Number(map.free_shipping_threshold) || 500,
      standardShippingFee:
        Number(map.standard_shipping_rate || map.standard_shipping_fee) || 60,
      razorpayEnabled,
    });
  } catch (err: unknown) {
    console.error('[Public Settings Error]:', err);
    return apiSuccess({
      upiId: '',
      upiPayeeName: 'Claypresso',
      whatsappNumber: '',
      operatingStatus: 'ACCEPTING_ORDERS',
      announcementText: '',
      freeShippingThreshold: 500,
      standardShippingFee: 60,
      razorpayEnabled,
    });
  }
}
