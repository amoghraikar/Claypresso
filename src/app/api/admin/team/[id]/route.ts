import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { requireAdminUser, logAdminAudit } from '@/lib/auth';
import { apiSuccess, apiError } from '@/lib/response';

/**
 * DELETE /api/admin/team/[id]
 * Removes another Studio Admin account (prevents self-removal and removing the last admin).
 */
export async function DELETE(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    const admin = await requireAdminUser(req);
    const { id } = await context.params;

    if (id === admin.userId) {
      return apiError('You cannot remove the account you are currently signed in with.', 400);
    }

    const target = await prisma.user.findUnique({
      where: { id },
      select: { id: true, email: true, role: true },
    });

    if (!target || target.role !== 'ADMIN') {
      return apiError('Team admin account not found.', 404);
    }

    const adminCount = await prisma.user.count({
      where: { role: 'ADMIN' },
    });
    if (adminCount <= 1) {
      return apiError('You must keep at least one studio owner account.', 400);
    }

    await prisma.user.delete({
      where: { id },
    });

    await logAdminAudit(admin, 'DELETE_TEAM_ADMIN', 'User', id, { email: target.email });

    return apiSuccess({ success: true });
  } catch (err: any) {
    if (err.message === 'UNAUTHORIZED_ADMIN') {
      return apiError('Admin authorization required', 403, 'FORBIDDEN');
    }
    return apiError('Failed to remove team admin', 500);
  }
}
