import { describe, it, expect } from 'vitest';
import {
  loginSchema,
  registerSchema,
  createOrderSchema,
  adjustInventorySchema,
  createDiscountSchema,
  adminSetupSchema,
} from '../validation';

describe('validation schemas', () => {
  it('validates login and lowercases email', () => {
    const res = loginSchema.safeParse({ email: '  Priya@Example.COM ', password: 'secret' });
    expect(res.success).toBe(true);
    if (res.success) {
      expect(res.data.email).toBe('priya@example.com');
      expect(res.data.remember).toBe(true);
    }
  });

  it('rejects short registration password', () => {
    const res = registerSchema.safeParse({
      firstName: 'Ananya',
      email: 'ananya@example.com',
      password: '123',
    });
    expect(res.success).toBe(false);
  });

  it('enforces India-only shipping and 6-digit PIN on orders', () => {
    const base = {
      customer: {
        fullName: 'Priya Sharma',
        email: 'priya@example.com',
        phone: '+91 98765 43210',
      },
      shippingAddress: {
        addressLine1: '42 Indiranagar',
        city: 'Bengaluru',
        pincode: '560038',
        country: 'India',
      },
      items: [{ productId: 'prod_1', quantity: 2 }],
    };

    expect(createOrderSchema.safeParse(base).success).toBe(true);
    expect(
      createOrderSchema.safeParse({
        ...base,
        shippingAddress: { ...base.shippingAddress, country: 'United States' },
      }).success
    ).toBe(false);
    expect(
      createOrderSchema.safeParse({
        ...base,
        shippingAddress: { ...base.shippingAddress, pincode: '1234' },
      }).success
    ).toBe(false);
    expect(createOrderSchema.safeParse({ ...base, items: [] }).success).toBe(false);
  });

  it('requires either newStock or adjustment for inventory updates', () => {
    expect(adjustInventorySchema.safeParse({ productId: 'p1' }).success).toBe(false);
    expect(adjustInventorySchema.safeParse({ productId: 'p1', newStock: -1 }).success).toBe(false);
    expect(adjustInventorySchema.safeParse({ productId: 'p1', newStock: 5 }).success).toBe(true);
    expect(adjustInventorySchema.safeParse({ productId: 'p1', adjustment: -2 }).success).toBe(true);
  });

  it('uppercases discount codes and rejects non-positive values', () => {
    const ok = createDiscountSchema.safeParse({ code: 'festive10', value: 10 });
    expect(ok.success).toBe(true);
    if (ok.success) expect(ok.data.code).toBe('FESTIVE10');
    expect(createDiscountSchema.safeParse({ code: 'BAD', value: 0 }).success).toBe(false);
  });

  it('enforces 8+ character password for owner setup', () => {
    expect(
      adminSetupSchema.safeParse({
        name: 'Owner',
        email: 'owner@claypresso.com',
        password: 'short',
      }).success
    ).toBe(false);
    expect(
      adminSetupSchema.safeParse({
        name: 'Owner',
        email: 'owner@claypresso.com',
        password: 'StrongPassword123!',
      }).success
    ).toBe(true);
  });
});
