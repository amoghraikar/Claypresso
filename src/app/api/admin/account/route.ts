import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import {
  requireAdminUser,
  hashPassword,
  verifyPassword,
  signAuthToken,
  logAdminAudit,
  AUTH_COOKIE_NAME,
} from '@/lib/auth';
import { apiSuccess, apiError } from '@/lib/response';

const DEFAULT_STARTER_EMAIL = 'admin@claypresso.com';

/**
 * GET /api/admin/account
 * Returns the currently signed-in owner's profile details.
 */
export async function GET(req: NextRequest) {
  try {
    const session = await requireAdminUser(req);

    const user = await prisma.user.findUnique({
      where: { id: session.userId },
      select: {
        id: true,
        name: true,
        email: true,
        phone: true,
        role: true,
        createdAt: true,
      },
    });

    if (!user) {
      return apiError('Owner account not found.', 404);
    }

    return apiSuccess({
      ...user,
      isDefaultEmail: user.email === DEFAULT_STARTER_EMAIL,
    });
  } catch (err: any) {
    if (err.message === 'UNAUTHORIZED_ADMIN') {
      return apiError('Admin authorization required', 403, 'FORBIDDEN');
    }
    return apiError('Failed to load owner account', 500);
  }
}

/**
 * PATCH /api/admin/account
 * Allows the signed-in owner to personalize her name, email, phone, and password.
 * Requires currentPassword when changing email or password.
 */
export async function PATCH(req: NextRequest) {
  try {
    const session = await requireAdminUser(req);
    const body = await req.json();
    const { name, email, phone, currentPassword, newPassword } = body;

    const user = await prisma.user.findUnique({
      where: { id: session.userId },
    });

    if (!user) {
      return apiError('Owner account not found.', 404);
    }

    const cleanName = name !== undefined ? String(name).trim() : user.name;
    const cleanEmail = email !== undefined ? String(email).trim().toLowerCase() : user.email;
    const cleanPhone = phone !== undefined ? String(phone).trim() : user.phone;

    if (!cleanName) {
      return apiError('Name cannot be empty.', 400);
    }

    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(cleanEmail)) {
      return apiError('Please enter a valid email address.', 400);
    }

    const isChangingEmail = cleanEmail !== user.email;
    const isChangingPassword = Boolean(newPassword && String(newPassword).length > 0);

    if (isChangingEmail || isChangingPassword) {
      if (!currentPassword) {
        return apiError(
          'Please enter your current password to change your email or password.',
          400
        );
      }

      const validCurrent = await verifyPassword(String(currentPassword), user.passwordHash);
      if (!validCurrent) {
        return apiError('Your current password is incorrect.', 401, 'INVALID_PASSWORD');
      }
    }

    if (isChangingEmail) {
      const taken = await prisma.user.findUnique({
        where: { email: cleanEmail },
        select: { id: true },
      });
      if (taken && taken.id !== user.id) {
        return apiError('That email address is already used by another account.', 409);
      }
    }

    if (isChangingPassword && String(newPassword).length < 8) {
      return apiError('Your new password must be at least 8 characters long.', 400);
    }

    const updateData: {
      name: string;
      email: string;
      phone: string | null;
      passwordHash?: string;
    } = {
      name: cleanName,
      email: cleanEmail,
      phone: cleanPhone || null,
    };

    if (isChangingPassword) {
      updateData.passwordHash = await hashPassword(String(newPassword));
    }

    const updated = await prisma.user.update({
      where: { id: user.id },
      data: updateData,
      select: {
        id: true,
        name: true,
        email: true,
        phone: true,
        role: true,
        createdAt: true,
      },
    });

    // Re-issue session token so cookie stays in sync with updated email/name
    const token = await signAuthToken({
      userId: updated.id,
      email: updated.email,
      role: 'ADMIN',
      name: updated.name,
    });

    await logAdminAudit(
      { userId: updated.id, email: updated.email, role: 'ADMIN', name: updated.name },
      'UPDATE_OWNER_ACCOUNT',
      'User',
      updated.id,
      {
        emailChanged: isChangingEmail,
        passwordChanged: isChangingPassword,
      }
    );

    const nameParts = updated.name.split(' ');
    const response = apiSuccess({
      account: {
        ...updated,
        isDefaultEmail: updated.email === DEFAULT_STARTER_EMAIL,
      },
      user: {
        id: updated.id,
        firstName: nameParts[0] || updated.name,
        lastName: nameParts.slice(1).join(' '),
        email: updated.email,
        phone: updated.phone,
        role: updated.role,
      },
      message: isChangingPassword
        ? 'Your owner account and password have been updated.'
        : 'Your owner account details have been saved.',
    });

    response.cookies.set(AUTH_COOKIE_NAME, token, {
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      path: '/',
      maxAge: 7 * 24 * 60 * 60,
    });

    return response;
  } catch (err: any) {
    if (err.message === 'UNAUTHORIZED_ADMIN') {
      return apiError('Admin authorization required', 403, 'FORBIDDEN');
    }
    console.error('Update owner account error:', err);
    return apiError('Failed to update owner account', 500);
  }
}
