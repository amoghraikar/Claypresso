import { isMobileGoogleOAuthConfigured, isWebGoogleOAuthConfigured } from '@/lib/googleOAuth';
import { apiSuccess } from '@/lib/response';

export async function GET() {
  return apiSuccess({
    webEnabled: isWebGoogleOAuthConfigured(),
    mobileEnabled: isMobileGoogleOAuthConfigured(),
    clientId: process.env.GOOGLE_CLIENT_ID?.trim() || null,
  });
}
