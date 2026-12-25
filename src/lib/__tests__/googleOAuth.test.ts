import { describe, it, expect, afterEach } from 'vitest';
import { isAllowedAdminEmail, safeRelativeRedirect } from '../googleOAuth';

describe('googleOAuth helpers', () => {
  const prevAllowed = process.env.ADMIN_ALLOWED_EMAILS;

  afterEach(() => {
    if (prevAllowed === undefined) delete process.env.ADMIN_ALLOWED_EMAILS;
    else process.env.ADMIN_ALLOWED_EMAILS = prevAllowed;
  });

  it('matches ADMIN_ALLOWED_EMAILS case-insensitively and trims whitespace', () => {
    process.env.ADMIN_ALLOWED_EMAILS = ' Owner@Claypresso.com , coowner@example.com ';
    expect(isAllowedAdminEmail('owner@claypresso.com')).toBe(true);
    expect(isAllowedAdminEmail('COOWNER@EXAMPLE.COM')).toBe(true);
    expect(isAllowedAdminEmail('random@gmail.com')).toBe(false);
  });

  it('rejects everyone when ADMIN_ALLOWED_EMAILS is unset or empty', () => {
    delete process.env.ADMIN_ALLOWED_EMAILS;
    expect(isAllowedAdminEmail('anyone@gmail.com')).toBe(false);
  });

  it('sanitizes OAuth redirects to prevent open redirects and /admin leaks', () => {
    expect(safeRelativeRedirect('/checkout')).toBe('/checkout');
    expect(safeRelativeRedirect('/custom/request')).toBe('/custom/request');
    expect(safeRelativeRedirect('https://evil.com')).toBe('/account');
    expect(safeRelativeRedirect('//evil.com')).toBe('/account');
    expect(safeRelativeRedirect('/admin')).toBe('/account');
    expect(safeRelativeRedirect(null)).toBe('/account');
  });
});
