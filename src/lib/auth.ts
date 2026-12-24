import { SignJWT, jwtVerify } from 'jose';
import bcrypt from 'bcryptjs';
import { cookies } from 'next/headers';
import { NextRequest } from 'next/server';
import { prisma } from './prisma';

const AUTH_COOKIE_NAME = 'claypresso_auth_token';
const DEV_FALLBACK_SECRET = 'claypresso-dev-only-secret-do-not-use-in-production';

let cachedSecret: Uint8Array | null = null;

function getJwtSecret(): Uint8Array {
  if (cachedSecret) return cachedSecret;

  const envSecret = process.env.AUTH_SECRET?.trim() || process.env.JWT_SECRET?.trim();
  if (envSecret && envSecret.length >= 16) {
    cachedSecret = new TextEncoder().encode(envSecret);
    return cachedSecret;
  }

  if (process.env.NODE_ENV === 'production') {
    throw new Error(
      'CRITICAL: AUTH_SECRET (min 16 chars) must be set in production environment variables.'
    );
  }

  // Only permitted in local development / unit tests
  cachedSecret = new TextEncoder().encode(DEV_FALLBACK_SECRET);
  return cachedSecret;
}

export interface TokenPayload {
  userId: string;
  email: string;
  role: 'CUSTOMER' | 'ADMIN';
  name: string;
}

/**
 * Hash plain password with bcrypt (salt rounds = 10).
 */
export async function hashPassword(password: string): Promise<string> {
  return bcrypt.hash(password, 10);
}

/**
 * Verify plaintext password against stored bcrypt hash.
 */
export async function verifyPassword(password: string, hash: string): Promise<boolean> {
  return bcrypt.compare(password, hash);
}

/**
 * Sign JWT session token.
 */
export async function signAuthToken(payload: TokenPayload): Promise<string> {
  return new SignJWT({ ...payload })
    .setProtectedHeader({ alg: 'HS256' })
    .setIssuedAt()
    .setExpirationTime('7d')
    .sign(getJwtSecret());
}

/**
 * Verify JWT session token and extract payload.
 */
export async function verifyAuthToken(token: string): Promise<TokenPayload | null> {
  try {
    const { payload } = await jwtVerify(token, getJwtSecret());
    const userId = typeof payload.userId === 'string' ? payload.userId : null;
    const email = typeof payload.email === 'string' ? payload.email : null;
    const role = payload.role === 'ADMIN' || payload.role === 'CUSTOMER' ? payload.role : null;
    const name = typeof payload.name === 'string' ? payload.name : '';

    if (!userId || !email || !role) return null;
    return { userId, email, role, name };
  } catch {
    return null;
  }
}

/**
 * Extract authenticated user session from NextRequest (via cookies or Bearer Authorization header).
 */
export async function getSessionUser(req?: NextRequest): Promise<TokenPayload | null> {
  let token: string | undefined;

  if (req) {
    const authHeader = req.headers.get('authorization');
    if (authHeader?.startsWith('Bearer ')) {
      token = authHeader.substring(7);
    } else {
      const cookie = req.cookies.get(AUTH_COOKIE_NAME);
      token = cookie?.value;
    }
  } else {
    try {
      const cookieStore = await cookies();
      token = cookieStore.get(AUTH_COOKIE_NAME)?.value;
    } catch {
      // Running in environment without cookies()
    }
  }

  if (!token) return null;
  return verifyAuthToken(token);
}

/**
 * Requires the current session to have ADMIN role. Throws Error if unauthorized.
 */
export async function requireAdminUser(req?: NextRequest): Promise<TokenPayload> {
  const user = await getSessionUser(req);
  if (!user || user.role !== 'ADMIN') {
    throw new Error('UNAUTHORIZED_ADMIN');
  }
  return user;
}

/**
 * Records an entry into the admin AuditLog.
 */
export async function logAdminAudit(
  admin: TokenPayload,
  action: string,
  entity: string,
  entityId: string,
  details?: Record<string, unknown>
) {
  try {
    await prisma.auditLog.create({
      data: {
        userId: admin.userId,
        userName: admin.name,
        action,
        entity,
        entityId,
        details: details ? JSON.stringify(details) : null,
      },
    });
  } catch (e) {
    console.error('Failed to write audit log:', e);
  }
}

export { AUTH_COOKIE_NAME };
