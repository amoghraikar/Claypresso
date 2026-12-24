import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { verifyPassword, signAuthToken, AUTH_COOKIE_NAME } from '@/lib/auth';
import { checkRateLimit, getClientIp } from '@/lib/rateLimit';
import { loginSchema, getFirstZodError } from '@/lib/validation';
import { apiSuccess, apiError } from '@/lib/response';

export async function POST(req: NextRequest) {
  try {
    const clientIp = getClientIp(req);
    const rateCheck = checkRateLimit(`login_${clientIp}`, { limit: 10, windowMs: 60_000 });
    if (!rateCheck.allowed) {
      return apiError('Too many login attempts. Please try again in 1 minute.', 429, 'RATE_LIMITED');
    }

    const rawBody: unknown = await req.json();
    const parsed = loginSchema.safeParse(rawBody);
    if (!parsed.success) {
      return apiError(getFirstZodError(parsed.error), 400, 'VALIDATION_ERROR');
    }

    const { email, password, remember } = parsed.data;

    const user = await prisma.user.findUnique({
      where: { email },
    });

    if (!user) {
      return apiError('Invalid email or password', 401, 'INVALID_CREDENTIALS');
    }

    const isMatch = await verifyPassword(password, user.passwordHash);
    if (!isMatch) {
      return apiError('Invalid email or password', 401, 'INVALID_CREDENTIALS');
    }

    const nameParts = (user.name || '').split(' ');
    const firstName = nameParts[0] || 'Friend';
    const lastName = nameParts.slice(1).join(' ') || '';
    const role: 'CUSTOMER' | 'ADMIN' = user.role === 'ADMIN' ? 'ADMIN' : 'CUSTOMER';

    const token = await signAuthToken({
      userId: user.id,
      email: user.email,
      role,
      name: user.name,
    });

    const response = apiSuccess({
      user: {
        id: user.id,
        firstName,
        lastName,
        email: user.email,
        phone: user.phone,
        role,
      },
      token,
    });

    response.cookies.set(AUTH_COOKIE_NAME, token, {
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      path: '/',
      maxAge: remember ? 7 * 24 * 60 * 60 : undefined,
    });

    return response;
  } catch (error: unknown) {
    console.error('Login error:', error);
    return apiError('Failed to sign in', 500, 'SERVER_ERROR');
  }
}
