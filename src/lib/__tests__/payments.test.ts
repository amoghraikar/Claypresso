import { describe, it, expect, afterEach } from 'vitest';
import { RazorpayPaymentProvider } from '../payments/razorpayProvider';

const provider = new RazorpayPaymentProvider();

describe('RazorpayPaymentProvider security', () => {
  const mutableEnv = process.env as Record<string, string | undefined>;
  const prevNodeEnv = mutableEnv.NODE_ENV;
  const prevKeyId = mutableEnv.RAZORPAY_KEY_ID;
  const prevKeySecret = mutableEnv.RAZORPAY_KEY_SECRET;
  const prevWebhookSecret = mutableEnv.RAZORPAY_WEBHOOK_SECRET;

  afterEach(() => {
    mutableEnv.NODE_ENV = prevNodeEnv;
    if (prevKeyId === undefined) delete mutableEnv.RAZORPAY_KEY_ID;
    else mutableEnv.RAZORPAY_KEY_ID = prevKeyId;
    if (prevKeySecret === undefined) delete mutableEnv.RAZORPAY_KEY_SECRET;
    else mutableEnv.RAZORPAY_KEY_SECRET = prevKeySecret;
    if (prevWebhookSecret === undefined) delete mutableEnv.RAZORPAY_WEBHOOK_SECRET;
    else mutableEnv.RAZORPAY_WEBHOOK_SECRET = prevWebhookSecret;
  });

  it('rejects sandbox payment tokens in production when keys are missing', async () => {
    mutableEnv.NODE_ENV = 'production';
    delete mutableEnv.RAZORPAY_KEY_ID;
    delete mutableEnv.RAZORPAY_KEY_SECRET;

    const res = await provider.verifyPayment({
      orderId: 'ord_1',
      paymentId: 'pay_test_1234',
      signature: 'mock_verified_signature',
      gatewayOrderId: 'order_test_1',
    });

    expect(res.verified).toBe(false);
    expect(res.error).toMatch(/not configured/i);
  });

  it('rejects webhooks in production without RAZORPAY_WEBHOOK_SECRET', async () => {
    mutableEnv.NODE_ENV = 'production';
    delete mutableEnv.RAZORPAY_WEBHOOK_SECRET;

    const res = await provider.verifyWebhook('{"event":"payment.captured"}', 'test_webhook_signature');
    expect(res.verified).toBe(false);
    expect(res.error).toMatch(/RAZORPAY_WEBHOOK_SECRET/i);
  });

  it('rejects mismatched-length signatures without throwing RangeError', async () => {
    mutableEnv.RAZORPAY_KEY_ID = 'rzp_test_key';
    mutableEnv.RAZORPAY_KEY_SECRET = 'super_secret_123';

    const res = await provider.verifyPayment({
      orderId: 'ord_1',
      paymentId: 'pay_real_123',
      signature: 'short',
      gatewayOrderId: 'order_real_1',
    });

    expect(res.verified).toBe(false);
    expect(res.error).toMatch(/invalid payment signature/i);
  });
});
