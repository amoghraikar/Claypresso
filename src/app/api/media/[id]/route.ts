import { NextRequest, NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';

/**
 * GET /api/media/[id]
 * Serves persisted uploaded images from PostgreSQL with aggressive immutable caching
 * so browsers and Vercel's Edge CDN cache each photo after the first request.
 */
export async function GET(
  _req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    const { id } = await context.params;
    const cleanId = (id || '').trim();
    if (!cleanId || !/^[a-zA-Z0-9_-]{8,64}$/.test(cleanId)) {
      return NextResponse.json({ error: 'Invalid media ID' }, { status: 400 });
    }

    const asset = await prisma.mediaAsset.findUnique({
      where: { id: cleanId },
      select: { data: true, mimeType: true, size: true },
    });

    if (!asset) {
      return NextResponse.json({ error: 'Image not found' }, { status: 404 });
    }

    return new NextResponse(Buffer.from(asset.data), {
      status: 200,
      headers: {
        'Content-Type': asset.mimeType,
        'Content-Length': String(asset.size),
        'Cache-Control': 'public, max-age=31536000, immutable',
        'X-Content-Type-Options': 'nosniff',
      },
    });
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : 'Failed to load image';
    console.error('[Media Serve Error]:', msg);
    return NextResponse.json({ error: 'Failed to load image' }, { status: 500 });
  }
}
