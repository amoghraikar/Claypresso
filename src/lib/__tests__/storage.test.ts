import { describe, it, expect, afterEach } from 'vitest';
import { StorageService } from '../storage/storageService';

const storage = new StorageService();

// Minimal valid PNG header magic bytes
const validPngBuffer = Buffer.from([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d,
]);

describe('StorageService', () => {
  const prevDriver = process.env.STORAGE_DRIVER;

  afterEach(() => {
    if (prevDriver === undefined) delete process.env.STORAGE_DRIVER;
    else process.env.STORAGE_DRIVER = prevDriver;
  });

  it('accepts valid PNG with matching MIME and magic bytes', () => {
    const res = storage.validateFile(validPngBuffer, 'charm.png', 'image/png');
    expect(res.valid).toBe(true);
  });

  it('rejects disguised files with invalid magic bytes', () => {
    const fakePng = Buffer.from('not really a png file content!!');
    const res = storage.validateFile(fakePng, 'evil.png', 'image/png');
    expect(res.valid).toBe(false);
    expect(res.error).toMatch(/magic bytes/i);
  });

  it('rejects disallowed MIME types and extensions', () => {
    expect(storage.validateFile(validPngBuffer, 'script.svg', 'image/svg+xml').valid).toBe(false);
    expect(storage.validateFile(validPngBuffer, 'charm.png', 'application/octet-stream').valid).toBe(
      false
    );
  });

  it('throws loudly instead of returning fake URLs when S3 is selected', async () => {
    process.env.STORAGE_DRIVER = 's3';
    await expect(
      storage.upload({
        buffer: validPngBuffer,
        filename: 'charm.png',
        mimeType: 'image/png',
        folder: 'products',
      })
    ).rejects.toThrow(/S3 storage driver is not implemented/i);
  });
});
