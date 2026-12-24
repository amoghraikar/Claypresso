import { z } from 'zod';

/**
 * Shared Zod validation schemas for Claypresso API routes.
 * Keeps request parsing strict, typed, and consistent across web + mobile clients.
 */

export const emailSchema = z
  .string()
  .trim()
  .toLowerCase()
  .regex(/^[^\s@]+@[^\s@]+\.[^\s@]+$/, 'Please enter a valid email address.');

export const phoneSchema = z
  .string()
  .trim()
  .refine((val) => val.replace(/[\s\-()+]/g, '').length >= 10, {
    message: 'Please enter a valid 10-digit phone number.',
  });

export const loginSchema = z.object({
  email: emailSchema,
  password: z.string().min(1, 'Password is required.'),
  remember: z.boolean().optional().default(true),
});

export const registerSchema = z.object({
  firstName: z.string().trim().min(1, 'First name is required.').max(80),
  lastName: z.string().trim().max(80).optional().default(''),
  email: emailSchema,
  password: z.string().min(6, 'Password must be at least 6 characters long.').max(128),
  phone: z.string().trim().max(24).optional(),
});

export const adminSetupSchema = z.object({
  name: z.string().trim().min(1, 'Please enter your name.').max(120),
  email: emailSchema,
  phone: z.string().trim().max(24).optional().default(''),
  password: z.string().min(8, 'Please choose a password with at least 8 characters.').max(128),
  inviteCode: z.string().trim().optional().default(''),
});

export const updateOwnerAccountSchema = z.object({
  name: z.string().trim().min(1, 'Name cannot be empty.').max(120).optional(),
  email: emailSchema.optional(),
  phone: z.string().trim().max(24).optional(),
  currentPassword: z.string().optional(),
  newPassword: z
    .string()
    .min(8, 'Your new password must be at least 8 characters long.')
    .max(128)
    .optional(),
});

export const teamMemberSchema = z.object({
  name: z.string().trim().min(1, 'Please enter their full name.').max(120),
  email: emailSchema,
  phone: z.string().trim().max(24).optional().default(''),
  password: z.string().min(8, 'Please set a password with at least 8 characters.').max(128),
});

export const orderItemInputSchema = z.object({
  productId: z.string().min(1, 'Product ID is required.'),
  variantId: z.string().min(1).nullable().optional(),
  quantity: z.coerce.number().int().positive('Item quantity must be a positive integer.'),
});

export const createOrderSchema = z.object({
  customer: z.object({
    fullName: z.string().trim().min(1, 'Customer full name is required.').max(120),
    email: emailSchema,
    phone: phoneSchema,
  }),
  shippingAddress: z.object({
    addressLine1: z.string().trim().min(1, 'Street address is required.').max(240),
    addressLine2: z.string().trim().max(240).optional(),
    city: z.string().trim().min(1, 'City is required.').max(100),
    state: z.string().trim().max(100).optional(),
    pincode: z.string().trim().regex(/^[1-9][0-9]{5}$/, 'Enter a valid 6-digit Indian PIN code.'),
    country: z
      .string()
      .trim()
      .optional()
      .default('India')
      .refine((v) => ['india', 'in'].includes(v.toLowerCase()), {
        message: 'Claypresso currently only ships to addresses within India.',
      }),
  }),
  items: z.array(orderItemInputSchema).min(1, 'Order must contain at least one item.'),
  paymentMethod: z.enum(['UPI', 'CARD']).optional().default('UPI'),
  discountCode: z.string().trim().max(40).optional(),
  isSimulation: z.boolean().optional().default(false),
});

export const adjustInventorySchema = z
  .object({
    productId: z.string().min(1, 'Product ID is required.'),
    variantId: z.string().min(1).optional(),
    adjustment: z.coerce.number().int().optional(),
    newStock: z.coerce.number().int().min(0, 'Stock cannot become negative.').optional(),
    reason: z.string().trim().max(200).optional().default('Manual correction'),
  })
  .refine((d) => d.newStock !== undefined || d.adjustment !== undefined, {
    message: 'Either adjustment or newStock must be provided.',
  });

export const createDiscountSchema = z.object({
  code: z
    .string()
    .trim()
    .min(2, 'Promo code is required.')
    .max(32)
    .transform((v) => v.toUpperCase()),
  type: z.enum(['PERCENTAGE', 'FIXED']).optional().default('PERCENTAGE'),
  value: z.coerce.number().positive('Discount value must be greater than zero.'),
  minimumOrderValue: z.coerce.number().min(0).optional().default(0),
  maximumDiscount: z.coerce.number().positive().nullable().optional(),
  usageLimit: z.coerce.number().int().positive().nullable().optional(),
  active: z.boolean().optional().default(true),
  expiresAt: z.string().datetime().nullable().optional(),
});

export const createProductSchema = z.object({
  name: z.string().trim().min(1, 'Product name is required.').max(140),
  slug: z.string().trim().max(160).optional(),
  description: z.string().trim().min(1, 'Description is required.').max(2000),
  categoryId: z.string().trim().optional(),
  categoryName: z.string().trim().optional(),
  collection: z.string().trim().nullable().optional(),
  price: z.coerce.number().positive('Price must be greater than zero.'),
  productionType: z.enum(['READY_MADE', 'MADE_TO_ORDER', 'CUSTOM']).optional().default('READY_MADE'),
  productionTime: z.string().trim().max(100).optional().default('Ready to ship'),
  customizable: z.boolean().optional().default(false),
  material: z.string().trim().max(200).optional().default('Polymer Clay, Nickel-Free Hardware'),
  dimensions: z.string().trim().max(100).optional().default('Varies'),
  stock: z.coerce.number().int().min(0, 'Stock cannot be negative.').optional().default(10),
  images: z.array(z.string().trim().min(1)).optional().default([]),
  badges: z.string().trim().optional().default(''),
});

/**
 * Extracts a clean human-readable message from a Zod validation result.
 */
export function getFirstZodError(error: z.ZodError): string {
  return error.issues[0]?.message || 'Invalid request payload.';
}
