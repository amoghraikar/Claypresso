import crypto from 'crypto';
import { createRemoteJWKSet, jwtVerify } from 'jose';
import { NextRequest } from 'next/server';
import { prisma } from './prisma';
import { hashPassword } from './auth';

const GOOGLE_JWKS = createRemoteJWKSet(new URL('https://www.googleapis.com/oauth2/v3/certs'));
const GOOGLE_ISSUERS = ['https://accounts.google.com', 'accounts.google.com'];

export interface VerifiedGoogleProfile {
  sub: string;
  email: string;
  name: string;
  picture?: string;
}

export function getAllowedGoogleClientIds(): string[] {
  const raw = [
    process.env.GOOGLE_CLIENT_ID,
    process.env.GOOGLE_ANDROID_CLIENT_ID,
    process.env.NEXT_PUBLIC_GOOGLE_CLIENT_ID,
  ];
  return raw
    .flatMap((v) => (v ? v.split(',') : []))
    .map((v) => v.trim())
    .filter(Boolean);
}

export function isWebGoogleOAuthConfigured(): boolean {
  return Boolean(
    process.env.GOOGLE_CLIENT_ID?.trim() && process.env.GOOGLE_CLIENT_SECRET?.trim()
  );
}

export function isMobileGoogleOAuthConfigured(): boolean {
  return getAllowedGoogleClientIds().length > 0;
}

export function isAllowedAdminEmail(email: string): boolean {
  const raw = process.env.ADMIN_ALLOWED_EMAILS || '';
  const allowlist = raw
    .split(',')
    .map((e) => e.trim().toLowerCase())
    .filter(Boolean);
  return allowlist.includes(email.trim().toLowerCase());
}

/**
 * Cryptographically verifies a Google ID token against Google's official JWKS.
 * Checks signature, issuer, audience, and email_verified=true.
 */
export async function verifyGoogleIdToken(
  idToken: string,
  allowedAudiences?: string[]
): Promise<VerifiedGoogleProfile> {
  const audiences = allowedAudiences ?? getAllowedGoogleClientIds();
  if (audiences.length === 0) {
    throw new Error('GOOGLE_NOT_CONFIGURED');
  }

  const { payload } = await jwtVerify(idToken, GOOGLE_JWKS, {
    issuer: GOOGLE_ISSUERS,
    audience: audiences,
  });

  const email = typeof payload.email === 'string' ? payload.email.trim().toLowerCase() : '';
  const emailVerified = payload.email_verified === true;
  const sub = typeof payload.sub === 'string' ? payload.sub : '';
  const name =
    typeof payload.name === 'string' && payload.name.trim()
      ? payload.name.trim()
      : email.split('@')[0] || 'Claypresso Friend';
  const picture = typeof payload.picture === 'string' ? payload.picture : undefined;

  if (!sub || !email) {
    throw new Error('GOOGLE_INVALID_TOKEN');
  }
  if (!emailVerified) {
    throw new Error('GOOGLE_EMAIL_NOT_VERIFIED');
  }

  return { sub, email, name, picture };
}

/**
 * Finds or creates a Claypresso user from a verified Google profile.
 * - For storefront customers (`forAdmin: false`), always assigns `CUSTOMER` role.
 * - For Seller App owners (`forAdmin: true`), strictly requires an existing `ADMIN`
 *   record OR membership in `ADMIN_ALLOWED_EMAILS`.
 */
export async function findOrCreateGoogleUser(
  profile: VerifiedGoogleProfile,
  options: { forAdmin: boolean }
) {
  const existing = await prisma.user.findUnique({
    where: { email: profile.email },
  });

  if (options.forAdmin) {
    const allowedByEnv = isAllowedAdminEmail(profile.email);
    const alreadyAdmin = existing?.role === 'ADMIN';

    if (!alreadyAdmin && !allowedByEnv) {
      throw new Error('NOT_ALLOWED_ADMIN');
    }

    if (existing) {
      if (existing.role !== 'ADMIN' && allowedByEnv) {
        return prisma.user.update({
          where: { id: existing.id },
          data: { role: 'ADMIN' },
        });
      }
      return existing;
    }

    // Create new owner account using unguessable random password hash
    const randomPassword = crypto.randomBytes(36).toString('base64url');
    const passwordHash = await hashPassword(randomPassword);
    return prisma.user.create({
      data: {
        email: profile.email,
        name: profile.name,
        passwordHash,
        role: 'ADMIN',
      },
    });
  }

  // Customer storefront flow — never elevates role
  if (existing) {
    return existing;
  }

  const randomPassword = crypto.randomBytes(36).toString('base64url');
  const passwordHash = await hashPassword(randomPassword);
  const created = await prisma.user.create({
    data: {
      email: profile.email,
      name: profile.name,
      passwordHash,
      role: 'CUSTOMER',
    },
  });

  await prisma.wishlist.create({
    data: { userId: created.id },
  });

  return created;
}

/**
 * Computes the canonical OAuth redirect URI for Google callback.
 */
export function getGoogleRedirectUri(req: NextRequest): string {
  const configured = process.env.NEXT_PUBLIC_APP_URL?.trim().replace(/\/+$/, '');
  const origin = configured || req.nextUrl.origin;
  return `${origin}/api/auth/google/callback`;
}

/**
 * Sanitizes a post-login redirect path to prevent open redirects.
 */
export function safeRelativeRedirect(raw: string | null | undefined, fallback = '/account'): string {
  if (!raw || !raw.startsWith('/') || raw.startsWith('//') || raw.startsWith('/admin')) {
    return fallback;
  }
  return raw;
}
