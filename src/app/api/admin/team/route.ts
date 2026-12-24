import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { requireAdminUser, hashPassword, logAdminAudit } from '@/lib/auth';
import { apiSuccess, apiError } from '@/lib/response';

/**
 * GET /api/admin/team
 * List all Studio Owner / Admin accounts.
 */
export async function GET(req: NextRequest) {
  try {
    await requireAdminUser(req);

    const admins = await prisma.user.findMany({
      where: { role: 'ADMIN' },
      select: {
        id: true,
        name: true,
        email: true,
        phone: true,
        role: true,
        createdAt: true,
      },
      orderBy: { createdAt: 'asc' },
    });

    return apiSuccess(admins);
  } catch (err: any) {
    if (err.message === 'UNAUTHORIZED_ADMIN') {
      return apiError('Admin authorization required', 403, 'FORBIDDEN');
    }
    return apiError('Failed to load studio team', 500);
  }
}

/**
 * POST /api/admin/team
 * Allows an existing owner to create another Studio Owner / Team Admin login.
 */
export async function POST(req: NextRequest) {
  try {
    const admin = await requireAdminUser(req);
    const body = await req.json();
    const { name, email, phone, password } = body;

    if (!name || !String(name).trim()) {
      return apiError('Please enter their full name.', 400);
    }

    const cleanEmail = String(email || '').trim().toLowerCase();
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!cleanEmail || !emailRegex.test(cleanEmail)) {
      return apiError('Please enter a valid email address.', 400);
    }

    if (!password || String(password).length < 8) {
      return apiError('Please set a password with at least 8 characters.', 400);
    }

    const existing = await prisma.user.findUnique({
      where: { email: cleanEmail },
      select: { id: true },
    });

    if (existing) {
      return apiError('An account with this email address already exists.', 409);
    }

    const passwordHash = await hashPassword(String(password));

    const newAdmin = await prisma.user.create({
      data: {
        name: String(name).trim(),
        email: cleanEmail,
        phone: phone ? String(phone).trim() : null,
        passwordHash,
        role: 'ADMIN',
      },
      select: {
        id: true,
        name: true,
        email: true,
        phone: true,
        role: true,
        createdAt: true,
      },
    });

    await logAdminAudit(admin, 'CREATE_TEAM_ADMIN', 'User', newAdmin.id, {
      email: newAdmin.email,
      name: newAdmin.name,
    });

    return apiSuccess(newAdmin, 201);
  } catch (err: any) {
    if (err.message === 'UNAUTHORIZED_ADMIN') {
      return apiError('Admin authorization required', 403, 'FORBIDDEN');
    }
    console.error('Create team admin error:', err);
    return apiError('Failed to add team admin', 500);
  }
}
