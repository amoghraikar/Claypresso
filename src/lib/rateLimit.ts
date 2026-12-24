/**
 * Claypresso In-Memory Sliding Window Rate Limiter
 * Note: For multi-instance / serverless production deployments, swap this store
 * with Redis / Upstash so counters are shared across instances.
 */

interface RateLimitRecord {
  timestamps: number[];
  windowMs: number;
}

const rateLimitStore = new Map<string, RateLimitRecord>();

// Garbage collect expired buckets every 5 minutes using each record's own windowMs
if (typeof setInterval !== 'undefined') {
  const timer = setInterval(() => {
    const now = Date.now();
    for (const [key, record] of rateLimitStore.entries()) {
      record.timestamps = record.timestamps.filter((ts) => now - ts < record.windowMs);
      if (record.timestamps.length === 0) {
        rateLimitStore.delete(key);
      }
    }
  }, 300_000);
  // Prevent GC timer from blocking Node/Vitest process exit
  if (typeof timer === 'object' && 'unref' in timer && typeof timer.unref === 'function') {
    timer.unref();
  }
}

export interface RateLimitOptions {
  limit: number; // Max requests allowed
  windowMs: number; // In milliseconds (e.g. 60000 for 1 minute)
}

export interface RateLimitResult {
  allowed: boolean;
  remaining: number;
  resetMs: number;
}

export function checkRateLimit(
  identifier: string,
  options: RateLimitOptions = { limit: 20, windowMs: 60_000 }
): RateLimitResult {
  const now = Date.now();
  const windowStart = now - options.windowMs;

  let record = rateLimitStore.get(identifier);
  if (!record) {
    record = { timestamps: [], windowMs: options.windowMs };
    rateLimitStore.set(identifier, record);
  } else {
    record.windowMs = Math.max(record.windowMs, options.windowMs);
  }

  // Filter timestamps within current window
  record.timestamps = record.timestamps.filter((ts) => ts > windowStart);

  if (record.timestamps.length >= options.limit) {
    const oldestTimestamp = record.timestamps[0];
    const resetMs = Math.max(0, options.windowMs - (now - oldestTimestamp));
    return {
      allowed: false,
      remaining: 0,
      resetMs,
    };
  }

  record.timestamps.push(now);
  return {
    allowed: true,
    remaining: options.limit - record.timestamps.length,
    resetMs: options.windowMs,
  };
}

/**
 * Helper for tests to clear rate-limit state between assertions.
 */
export function resetRateLimitStore(): void {
  rateLimitStore.clear();
}

export function getClientIp(req: Request): string {
  const forwarded = req.headers.get('x-forwarded-for');
  if (forwarded) {
    return forwarded.split(',')[0].trim();
  }
  const realIp = req.headers.get('x-real-ip');
  if (realIp) {
    return realIp.trim();
  }
  return '127.0.0.1';
}
