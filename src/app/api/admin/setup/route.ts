import { NextRequest } from 'next/server';
import crypto from 'crypto';
import { prisma } from '@/lib/prisma';
import { hashPassword, signAuthToken, AUTH_COOKIE_NAME } from '@/lib/auth';
import { checkRateLimit, getClientIp } from '@/lib/rateLimit';
import { apiSuccess, apiError } from '@/lib/response';

const DEFAULT_STARTER_EMAIL = 'admin@claypresso.com';

function safeCompare(input: string, expected: string): boolean {
  const inputBuf = Buffer.from(input, 'utf8');
  const expectedBuf = Buffer.from(expected, 'utf8');
  if (inputBuf.length !== expectedBuf.length) {
    return false;
  }
  return crypto.timingSafeEqual(inputBuf, expectedBuf);
}

/**
 * GET /api/admin/setup
 * Reports whether first-time setup or invite-code admin sign-up is available.
 * Never exposes secrets or user records.
 */
export async function GET() {
  try {
    const adminCount = await prisma.user.count({
      where: { role: 'ADMIN' },
    });

    const signupCodeConfigured = Boolean(
      process.env.ADMIN_SIGNUP_CODE && process.env.ADMIN_SIGNUP_CODE.trim().length > 0
    );
    const isLocalDev = process.env.NODE_ENV !== 'production';
    let hasDefaultStarter = false;

    if (isLocalDev && adminCount > 0) {
      const starter = await prisma.user.findUnique({
        where: { email: DEFAULT_STARTER_EMAIL },
        select: { id: true, role: true },
      });
      hasDefaultStarter = Boolean(starter && starter.role === 'ADMIN');
    }

    return apiSuccess({
      needsSetup: adminCount === 0,
      signupCodeConfigured,
      hasDefaultStarter,
      isLocalDev,
    });
  } catch (err) {
    console.error('Admin setup status error:', err);
    return apiError('Failed to check studio setup status', 500);
  }
}

/**
 * POST /api/admin/setup
 * Creates a new Studio Owner / Admin account ONLY when:
 *   1) ADMIN_SIGNUP_CODE is configured in .env AND the submitted inviteCode matches it (constant-time), OR
 *   2) Zero ADMIN accounts exist in the database AND ADMIN_SIGNUP_CODE is not set (one-time bootstrap).
 *
 * Regular shoppers cannot create admin accounts through this endpoint or /api/auth/register.
 */
export async function POST(req: NextRequest) {
  try {
    const clientIp = getClientIp(req);
    const rateCheck = checkRateLimit(`admin_setup_${clientIp}`, {
      limit: 5,
      windowMs: 5 * 60 * 1000,
    });
    if (!rateCheck.allowed) {
      return apiError(
        'Too many attempts. Please wait 5 minutes and try again.',
        429,
        'RATE_LIMITED'
      );
    }

    const body = await req.json();
    const { name, email, phone, password, inviteCode } = body;

    const existingAdmins = await prisma.user.count({
      where: { role: 'ADMIN' },
    });
    const configuredCode = process.env.ADMIN_SIGNUP_CODE?.trim() || '';
    const needsBootstrap = existingAdmins === 0 && !configuredCode;

    if (!needsBootstrap) {
      if (!configuredCode) {
        return apiError(
          'Public admin sign-up is disabled. Ask an existing owner to add you in Settings, or set ADMIN_SIGNUP_CODE on the server.',
          403,
          'SIGNUP_DISABLED'
        );
      }

      const providedCode = String(inviteCode || '').trim();
      if (!providedCode || !safeCompare(providedCode, configuredCode)) {
        return apiError(
          'Invalid Owner Invite Code. Only authorized studio owners can create an admin account.',
          403,
          'INVALID_INVITE_CODE'
        );
      }
    }

    if (!name || !String(name).trim()) {
      return apiError('Please enter your name.', 400);
    }

    const cleanEmail = String(email || '').trim().toLowerCase();
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!cleanEmail || !emailRegex.test(cleanEmail)) {
      return apiError('Please enter a valid email address.', 400);
    }

    if (!password || String(password).length < 8) {
      return apiError('Please choose a password with at least 8 characters.', 400);
    }

    const existingEmail = await prisma.user.findUnique({
      where: { email: cleanEmail },
      select: { id: true },
    });
    if (existingEmail) {
      return apiError(
        'An account with this email already exists. Please sign in or use a different email.',
        409
      );
    }

    const passwordHash = await hashPassword(String(password));
    const cleanName = String(name).trim();
    const cleanPhone = phone ? String(phone).trim() : null;

    const owner = await prisma.user.create({
      data: {
        name: cleanName,
        email: cleanEmail,
        phone: cleanPhone,
        passwordHash,
        role: 'ADMIN',
      },
    });

    const token = await signAuthToken({
      userId: owner.id,
      email: owner.email,
      role: 'ADMIN',
      name: owner.name,
    });

    const nameParts = owner.name.split(' ');
    const firstName = nameParts[0] || owner.name;
    const lastName = nameParts.slice(1).join(' ');

    await prisma.auditLog.create({
      data: {
        userId: owner.id,
        userName: owner.name,
        action: needsBootstrap ? 'FIRST_OWNER_SETUP' : 'ADMIN_INVITE_SIGNUP',
        entity: 'User',
        entityId: owner.id,
        details: JSON.stringify({ email: owner.email }),
      },
    });

    const response = apiSuccess(
      {
        user: {
          id: owner.id,
          firstName,
          lastName,
          email: owner.email,
          phone: owner.phone,
          role: owner.role,
        },
        token,
      },
      201
    );

    response.cookies.set(AUTH_COOKIE_NAME, token, {
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      path: '/',
      maxAge: 7 * 24 * 60 * 60,
    });

    return response;
  } catch (err) {
    console.error('Admin setup error:', err);
    return apiError('Could not create the admin account. Please try again.', 500);
  }
}
