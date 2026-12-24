import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { requireAdminUser, logAdminAudit } from '@/lib/auth';
import { adjustInventorySchema, getFirstZodError } from '@/lib/validation';
import { apiSuccess, apiError } from '@/lib/response';

export async function POST(req: NextRequest) {
  try {
    const admin = await requireAdminUser(req);
    const rawBody: unknown = await req.json();
    const parsed = adjustInventorySchema.safeParse(rawBody);
    if (!parsed.success) {
      return apiError(getFirstZodError(parsed.error), 400, 'VALIDATION_ERROR');
    }

    const { productId, variantId, adjustment, newStock, reason } = parsed.data;

    const product = await prisma.product.findUnique({
      where: { id: productId },
    });

    if (!product) {
      return apiError('Product not found', 404);
    }

    const resultingStock =
      newStock !== undefined ? newStock : product.stock + (adjustment ?? 0);

    if (resultingStock < 0) {
      return apiError(
        `Stock cannot become negative. Attempted resulting stock: ${resultingStock}.`,
        400,
        'NEGATIVE_STOCK_PREVENTED'
      );
    }

    const nextStatus =
      resultingStock <= 0 ? 'OUT_OF_STOCK' : resultingStock <= 3 ? 'LOW_STOCK' : 'IN_STOCK';

    const updated = await prisma.$transaction(async (tx) => {
      const p = await tx.product.update({
        where: { id: productId },
        data: {
          stock: resultingStock,
          status: nextStatus,
        },
      });

      if (variantId) {
        await tx.productVariant.update({
          where: { id: variantId },
          data: { stock: resultingStock },
        });
        await tx.inventory.updateMany({
          where: { productId, variantId },
          data: { stock: resultingStock },
        });
      } else {
        await tx.inventory.updateMany({
          where: { productId },
          data: { stock: resultingStock },
        });
      }

      return p;
    });

    await logAdminAudit(admin, 'ADJUST_INVENTORY', 'Product', productId, {
      fromStock: product.stock,
      toStock: resultingStock,
      reason,
    });

    return apiSuccess({
      success: true,
      product: updated,
      message: `Stock for "${updated.name}" adjusted from ${product.stock} to ${resultingStock} (${reason}).`,
    });
  } catch (err: unknown) {
    if (err instanceof Error && err.message === 'UNAUTHORIZED_ADMIN') {
      return apiError('Admin authorization required', 403, 'FORBIDDEN');
    }
    const message = err instanceof Error ? err.message : 'Failed to adjust inventory';
    console.error('Inventory adjustment error:', message);
    return apiError(message, 500);
  }
}
