import { NextRequest } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { storageService } from '@/lib/storage';
import { checkRateLimit, getClientIp } from '@/lib/rateLimit';
import { apiSuccess, apiError } from '@/lib/response';

const ALLOWED_FOLDERS = new Set(['products', 'custom-requests', 'general'] as const);
type UploadFolder = 'products' | 'custom-requests' | 'general';

export async function POST(req: NextRequest) {
  try {
    const session = await getSessionUser(req);
    if (!session) {
      return apiError('Authentication required to upload files.', 401, 'UNAUTHORIZED');
    }

    const clientIp = getClientIp(req);
    const rateCheck = checkRateLimit(`upload_${session.userId}_${clientIp}`, {
      limit: 20,
      windowMs: 60_000,
    });
    if (!rateCheck.allowed) {
      return apiError(
        'Upload rate limit reached. Please wait a minute before uploading more files.',
        429,
        'RATE_LIMITED'
      );
    }

    const formData = await req.formData();
    const file = formData.get('file');
    const rawFolder = String(formData.get('folder') || 'general').trim();
    const folder: UploadFolder = ALLOWED_FOLDERS.has(rawFolder as UploadFolder)
      ? (rawFolder as UploadFolder)
      : 'general';

    // Only studio owners/admins may upload catalog product images
    if (folder === 'products' && session.role !== 'ADMIN') {
      return apiError('Admin authorization required to upload product images.', 403, 'FORBIDDEN');
    }

    if (!(file instanceof File)) {
      return apiError('No file provided for upload.', 400);
    }

    const arrayBuffer = await file.arrayBuffer();
    const buffer = Buffer.from(arrayBuffer);

    const result = await storageService.upload({
      buffer,
      filename: file.name,
      mimeType: file.type || 'application/octet-stream',
      folder,
    });

    return apiSuccess(result, 201);
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : 'File upload failed';
    console.error('[Upload Error]:', message);
    return apiError(message, 400);
  }
}
