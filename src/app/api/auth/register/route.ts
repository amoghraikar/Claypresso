import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { hashPassword, signAuthToken, AUTH_COOKIE_NAME } from '@/lib/auth';
import { registerSchema, getFirstZodError } from '@/lib/validation';
import { apiSuccess, apiError } from '@/lib/response';

export async function POST(req: NextRequest) {
  try {
    const rawBody: unknown = await req.json();
    const parsed = registerSchema.safeParse(rawBody);
    if (!parsed.success) {
      return apiError(getFirstZodError(parsed.error), 400, 'VALIDATION_ERROR');
    }

    const { firstName, lastName, email, password, phone } = parsed.data;

    const existing = await prisma.user.findUnique({
      where: { email },
      select: { id: true },
    });
    if (existing) {
      return apiError('An account with this email address already exists', 409, 'USER_EXISTS');
    }

    const passwordHash = await hashPassword(password);
    const fullName = `${firstName} ${lastName}`.trim();

    const user = await prisma.user.create({
      data: {
        email,
        passwordHash,
        name: fullName,
        phone: phone || null,
        role: 'CUSTOMER', // Strictly hardcoded — shoppers can never self-assign ADMIN
      },
    });

    await prisma.wishlist.create({
      data: { userId: user.id },
    });

    const token = await signAuthToken({
      userId: user.id,
      email: user.email,
      role: 'CUSTOMER',
      name: user.name,
    });

    const response = apiSuccess(
      {
        user: {
          id: user.id,
          firstName,
          lastName,
          email: user.email,
          phone: user.phone,
          role: 'CUSTOMER',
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
  } catch (error: unknown) {
    console.error('Registration error:', error);
    return apiError('Failed to create account', 500, 'SERVER_ERROR');
  }
}
