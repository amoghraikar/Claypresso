import { describe, it, expect, beforeEach, vi, afterEach } from 'vitest';
import { checkRateLimit, resetRateLimitStore } from '../rateLimit';

describe('checkRateLimit', () => {
  beforeEach(() => {
    resetRateLimitStore();
    vi.useFakeTimers();
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  it('allows up to limit requests and blocks the next one', () => {
    expect(checkRateLimit('user-1', { limit: 2, windowMs: 60_000 }).allowed).toBe(true);
    expect(checkRateLimit('user-1', { limit: 2, windowMs: 60_000 }).allowed).toBe(true);
    const blocked = checkRateLimit('user-1', { limit: 2, windowMs: 60_000 });
    expect(blocked.allowed).toBe(false);
    expect(blocked.remaining).toBe(0);
  });

  it('respects longer custom windowMs values', () => {
    const fiveMinutes = 5 * 60_000;
    for (let i = 0; i < 5; i++) {
      expect(checkRateLimit('setup-ip', { limit: 5, windowMs: fiveMinutes }).allowed).toBe(true);
    }
    // After 2 minutes, still inside the 5-minute window
    vi.advanceTimersByTime(2 * 60_000);
    expect(checkRateLimit('setup-ip', { limit: 5, windowMs: fiveMinutes }).allowed).toBe(false);

    // After 5+ minutes total, allowed again
    vi.advanceTimersByTime(4 * 60_000);
    expect(checkRateLimit('setup-ip', { limit: 5, windowMs: fiveMinutes }).allowed).toBe(true);
  });
});
