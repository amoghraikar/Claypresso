import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { requireAdminUser, logAdminAudit } from '@/lib/auth';
import { createDiscountSchema, getFirstZodError } from '@/lib/validation';
import { apiSuccess, apiError } from '@/lib/response';

export async function GET(req: NextRequest) {
  try {
    await requireAdminUser(req);

    const discounts = await prisma.discount.findMany({
      orderBy: { startsAt: 'desc' },
    });

    return apiSuccess(discounts);
  } catch (err: unknown) {
    if (err instanceof Error && err.message === 'UNAUTHORIZED_ADMIN') {
      return apiError('Admin authorization required', 403, 'FORBIDDEN');
    }
    return apiError('Failed to fetch discounts', 500);
  }
}

export async function POST(req: NextRequest) {
  try {
    const admin = await requireAdminUser(req);
    const rawBody: unknown = await req.json();
    const parsed = createDiscountSchema.safeParse(rawBody);
    if (!parsed.success) {
      return apiError(getFirstZodError(parsed.error), 400, 'VALIDATION_ERROR');
    }

    const { code, type, value, minimumOrderValue, maximumDiscount, usageLimit, active, expiresAt } =
      parsed.data;

    const existing = await prisma.discount.findUnique({ where: { code }, select: { id: true } });
    if (existing) {
      return apiError('A discount code with this name already exists.', 409);
    }

    const discount = await prisma.discount.create({
      data: {
        code,
        type,
        value,
        minimumOrderValue,
        maximumDiscount: maximumDiscount ?? null,
        usageLimit: usageLimit ?? null,
        active,
        expiresAt: expiresAt ? new Date(expiresAt) : null,
      },
    });

    await logAdminAudit(admin, 'CREATE_DISCOUNT', 'Discount', discount.id, { code: discount.code });

    return apiSuccess(discount, 201);
  } catch (err: unknown) {
    if (err instanceof Error && err.message === 'UNAUTHORIZED_ADMIN') {
      return apiError('Admin authorization required', 403, 'FORBIDDEN');
    }
    return apiError('Failed to create discount code', 500);
  }
}
