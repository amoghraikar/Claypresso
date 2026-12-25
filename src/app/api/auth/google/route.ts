import crypto from 'crypto';
import { NextRequest, NextResponse } from 'next/server';
import {
  getGoogleRedirectUri,
  isWebGoogleOAuthConfigured,
  safeRelativeRedirect,
} from '@/lib/googleOAuth';

const STATE_COOKIE = 'claypresso_oauth_state';
const REDIRECT_COOKIE = 'claypresso_oauth_redirect';

/**
 * GET /api/auth/google?redirect=/checkout
 * Initiates Google OAuth 2.0 Authorization Code flow for storefront customers.
 */
export async function GET(req: NextRequest) {
  if (!isWebGoogleOAuthConfigured()) {
    return NextResponse.redirect(
      new URL('/account/login?oauth_error=not_configured', req.url)
    );
  }

  const state = crypto.randomBytes(24).toString('base64url');
  const redirectPath = safeRelativeRedirect(req.nextUrl.searchParams.get('redirect'));
  const callbackUri = getGoogleRedirectUri(req);

  const googleAuthUrl = new URL('https://accounts.google.com/o/oauth2/v2/auth');
  googleAuthUrl.searchParams.set('client_id', process.env.GOOGLE_CLIENT_ID!.trim());
  googleAuthUrl.searchParams.set('redirect_uri', callbackUri);
  googleAuthUrl.searchParams.set('response_type', 'code');
  googleAuthUrl.searchParams.set('scope', 'openid email profile');
  googleAuthUrl.searchParams.set('state', state);
  googleAuthUrl.searchParams.set('prompt', 'select_account');

  const res = NextResponse.redirect(googleAuthUrl);
  const cookieOpts = {
    httpOnly: true,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax' as const,
    path: '/',
    maxAge: 600, // 10 minutes
  };
  res.cookies.set(STATE_COOKIE, state, cookieOpts);
  res.cookies.set(REDIRECT_COOKIE, redirectPath, cookieOpts);
  return res;
}
