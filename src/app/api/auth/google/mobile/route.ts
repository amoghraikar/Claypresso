import { NextRequest } from 'next/server';
import { z } from 'zod';
import { signAuthToken } from '@/lib/auth';
import { checkRateLimit, getClientIp } from '@/lib/rateLimit';
import {
  findOrCreateGoogleUser,
  isMobileGoogleOAuthConfigured,
  verifyGoogleIdToken,
} from '@/lib/googleOAuth';
import { apiSuccess, apiError } from '@/lib/response';

const mobileGoogleSchema = z.object({
  idToken: z.string().min(20, 'Google sign-in token is required.'),
});

/**
 * POST /api/auth/google/mobile
 * Verifies a Google ID token from the Claypresso Seller Android app.
 * Strictly permits ONLY existing ADMIN accounts or emails listed in ADMIN_ALLOWED_EMAILS.
 */
export async function POST(req: NextRequest) {
  try {
    const clientIp = getClientIp(req);
    const rateCheck = checkRateLimit(`google_mobile_${clientIp}`, {
      limit: 15,
      windowMs: 60_000,
    });
    if (!rateCheck.allowed) {
      return apiError('Too many sign-in attempts. Please wait a minute.', 429, 'RATE_LIMITED');
    }

    if (!isMobileGoogleOAuthConfigured()) {
      return apiError(
        'Google Sign-In is almost ready. Please use your email and password for now.',
        503,
        'GOOGLE_NOT_CONFIGURED'
      );
    }

    const rawBody: unknown = await req.json();
    const parsed = mobileGoogleSchema.safeParse(rawBody);
    if (!parsed.success) {
      return apiError('Could not read your Google sign-in response.', 400, 'VALIDATION_ERROR');
    }

    const profile = await verifyGoogleIdToken(parsed.data.idToken);
    const user = await findOrCreateGoogleUser(profile, { forAdmin: true });

    const nameParts = (user.name || '').split(' ');
    const firstName = nameParts[0] || 'Owner';
    const lastName = nameParts.slice(1).join(' ') || '';

    const token = await signAuthToken({
      userId: user.id,
      email: user.email,
      role: 'ADMIN',
      name: user.name,
    });

    return apiSuccess({
      user: {
        id: user.id,
        firstName,
        lastName,
        email: user.email,
        phone: user.phone,
        role: 'ADMIN',
      },
      token,
    });
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : '';
    if (msg === 'NOT_ALLOWED_ADMIN') {
      return apiError(
        'This Google account does not have Claypresso owner access.',
        403,
        'FORBIDDEN'
      );
    }
    if (msg === 'GOOGLE_EMAIL_NOT_VERIFIED') {
      return apiError('Please verify your Google email address first.', 401, 'UNVERIFIED_EMAIL');
    }
    console.error('[Google Mobile OAuth Error]:', msg);
    return apiError('Google sign-in could not be verified. Please try again.', 401, 'INVALID_TOKEN');
  }
}
