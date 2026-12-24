import { describe, it, expect } from 'vitest';
import { hashPassword, verifyPassword, signAuthToken, verifyAuthToken } from '../auth';

describe('auth helpers', () => {
  it('hashes and verifies passwords with bcrypt', async () => {
    const hash = await hashPassword('Claypresso2026!');
    expect(hash).not.toBe('Claypresso2026!');
    expect(await verifyPassword('Claypresso2026!', hash)).toBe(true);
    expect(await verifyPassword('WrongPassword!', hash)).toBe(false);
  });

  it('signs and verifies JWT payloads cleanly', async () => {
    const token = await signAuthToken({
      userId: 'u_123',
      email: 'owner@claypresso.com',
      role: 'ADMIN',
      name: 'Studio Owner',
    });

    const verified = await verifyAuthToken(token);
    expect(verified).toEqual({
      userId: 'u_123',
      email: 'owner@claypresso.com',
      role: 'ADMIN',
      name: 'Studio Owner',
    });
  });

  it('rejects tampered JWT tokens', async () => {
    const verified = await verifyAuthToken('not.a.valid.jwt');
    expect(verified).toBeNull();
  });
});
