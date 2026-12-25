import crypto from 'crypto';
import { NextRequest, NextResponse } from 'next/server';
import { AUTH_COOKIE_NAME, signAuthToken } from '@/lib/auth';
import {
  findOrCreateGoogleUser,
  getGoogleRedirectUri,
  isWebGoogleOAuthConfigured,
  safeRelativeRedirect,
  verifyGoogleIdToken,
} from '@/lib/googleOAuth';

const STATE_COOKIE = 'claypresso_oauth_state';
const REDIRECT_COOKIE = 'claypresso_oauth_redirect';

function safeEquals(a: string, b: string): boolean {
  const bufA = Buffer.from(a, 'utf8');
  const bufB = Buffer.from(b, 'utf8');
  return bufA.length === bufB.length && crypto.timingSafeEqual(bufA, bufB);
}

/**
 * GET /api/auth/google/callback
 * Exchanges Google auth code, verifies ID token via JWKS, creates/signs in customer.
 */
export async function GET(req: NextRequest) {
  const loginErrorUrl = (code: string) =>
    NextResponse.redirect(new URL(`/account/login?oauth_error=${encodeURIComponent(code)}`, req.url));

  const clearStateCookies = (res: NextResponse) => {
    res.cookies.delete(STATE_COOKIE);
    res.cookies.delete(REDIRECT_COOKIE);
    return res;
  };

  if (!isWebGoogleOAuthConfigured()) {
    return clearStateCookies(loginErrorUrl('not_configured'));
  }

  const errorParam = req.nextUrl.searchParams.get('error');
  if (errorParam) {
    return clearStateCookies(loginErrorUrl('cancelled'));
  }

  const code = req.nextUrl.searchParams.get('code') || '';
  const state = req.nextUrl.searchParams.get('state') || '';
  const expectedState = req.cookies.get(STATE_COOKIE)?.value || '';
  const redirectPath = safeRelativeRedirect(req.cookies.get(REDIRECT_COOKIE)?.value);

  if (!code || !state || !expectedState || !safeEquals(state, expectedState)) {
    return clearStateCookies(loginErrorUrl('invalid_state'));
  }

  try {
    const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        code,
        client_id: process.env.GOOGLE_CLIENT_ID!.trim(),
        client_secret: process.env.GOOGLE_CLIENT_SECRET!.trim(),
        redirect_uri: getGoogleRedirectUri(req),
        grant_type: 'authorization_code',
      }),
    });

    if (!tokenRes.ok) {
      return clearStateCookies(loginErrorUrl('token_exchange_failed'));
    }

    const tokenData = (await tokenRes.json()) as { id_token?: string };
    if (!tokenData.id_token) {
      return clearStateCookies(loginErrorUrl('missing_id_token'));
    }

    const profile = await verifyGoogleIdToken(tokenData.id_token, [
      process.env.GOOGLE_CLIENT_ID!.trim(),
    ]);

    const user = await findOrCreateGoogleUser(profile, { forAdmin: false });
    const role: 'CUSTOMER' | 'ADMIN' = user.role === 'ADMIN' ? 'ADMIN' : 'CUSTOMER';

    const jwt = await signAuthToken({
      userId: user.id,
      email: user.email,
      role,
      name: user.name,
    });

    const res = NextResponse.redirect(new URL(redirectPath, req.url));
    res.cookies.set(AUTH_COOKIE_NAME, jwt, {
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      path: '/',
      maxAge: 7 * 24 * 60 * 60,
    });
    return clearStateCookies(res);
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : 'oauth_failed';
    console.error('[Google OAuth Callback Error]:', msg);
    return clearStateCookies(loginErrorUrl('failed'));
  }
}
