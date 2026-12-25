import { PrismaClient } from '@prisma/client';
import { PrismaPg } from '@prisma/adapter-pg';

const globalForPrisma = globalThis as unknown as {
  prisma: PrismaClient | undefined;
};

function getPrismaClient(): PrismaClient {
  if (globalForPrisma.prisma) {
    return globalForPrisma.prisma;
  }

  const connectionString =
    process.env.DATABASE_URL_POOLED || process.env.DATABASE_URL;
  if (!connectionString) {
    throw new Error('DATABASE_URL environment variable is not set.');
  }

  const adapter = new PrismaPg({ connectionString, max: 5 });
  const client = new PrismaClient({
    adapter,
    log: process.env.NODE_ENV === 'development' ? ['error', 'warn'] : ['error'],
  });

  // Always cache on globalThis so Next.js build workers and warm serverless
  // containers reuse a single pool instead of exhausting Postgres connections.
  globalForPrisma.prisma = client;

  return client;
}

/**
 * Lazily initialized Prisma 7 client backed by `@prisma/adapter-pg`.
 * Defers reading `DATABASE_URL` until the first query so module imports
 * in unit tests and Next.js build analysis never fail prematurely.
 */
export const prisma = new Proxy({} as PrismaClient, {
  get(_target, prop, receiver) {
    const client = getPrismaClient();
    const value = Reflect.get(client, prop, receiver);
    return typeof value === 'function' ? value.bind(client) : value;
  },
});
