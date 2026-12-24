'use client';

import React, { useState, useEffect, Suspense } from 'react';
import Link from 'next/link';
import Image from 'next/image';
import { useRouter, useSearchParams } from 'next/navigation';
import {
  Lock,
  Mail,
  User as UserIcon,
  Phone,
  KeyRound,
  ArrowRight,
  ShieldAlert,
  ShieldCheck,
  Eye,
  EyeOff,
  Sparkles,
  CheckCircle2,
  HelpCircle,
  ChevronDown,
  ChevronUp,
} from 'lucide-react';
import { authService } from '@/services/authService';
import { apiClient } from '@/services/apiClient';

interface SetupStatus {
  needsSetup: boolean;
  signupCodeConfigured: boolean;
  hasDefaultStarter: boolean;
  isLocalDev: boolean;
}

const inputStyle: React.CSSProperties = {
  width: '100%',
  height: '46px',
  padding: '0 14px 0 40px',
  backgroundColor: '#221611',
  border: '1.5px solid rgba(232, 220, 209, 0.2)',
  borderRadius: '12px',
  color: '#FFF6EE',
  fontSize: '14px',
  outline: 'none',
  transition: 'border-color 150ms ease, box-shadow 150ms ease',
};

const labelStyle: React.CSSProperties = {
  display: 'block',
  fontSize: '11.5px',
  fontWeight: 700,
  letterSpacing: '0.05em',
  textTransform: 'uppercase',
  color: '#D4C9BC',
  marginBottom: '6px',
};

function AdminLoginForm() {
  const router = useRouter();
  const searchParams = useSearchParams();

  const [checkingSetup, setCheckingSetup] = useState(true);
  const [mode, setMode] = useState<'login' | 'signup'>('login');
  const [setupStatus, setSetupStatus] = useState<SetupStatus>({
    needsSetup: false,
    signupCodeConfigured: false,
    hasDefaultStarter: false,
    isLocalDev: false,
  });

  // Login fields
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);

  // Admin Sign Up fields
  const [inviteCode, setInviteCode] = useState('');
  const [ownerName, setOwnerName] = useState('');
  const [ownerEmail, setOwnerEmail] = useState('');
  const [ownerPhone, setOwnerPhone] = useState('');
  const [ownerPassword, setOwnerPassword] = useState('');
  const [ownerConfirmPassword, setOwnerConfirmPassword] = useState('');
  const [showSetupPassword, setShowSetupPassword] = useState(false);

  const [showHelp, setShowHelp] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    let active = true;

    async function init() {
      const user = authService.getCurrentUser();
      if (user && user.role === 'ADMIN') {
        try {
          const meRes = await apiClient.get<any>('/api/auth/me');
          if (meRes.success && meRes.data?.role === 'ADMIN') {
            const redirectUrl = searchParams.get('returnUrl') || '/admin';
            router.replace(redirectUrl);
            return;
          }
        } catch {
          // Stay on login page if session expired
        }
      }

      try {
        const res = await apiClient.get<SetupStatus>('/api/admin/setup');
        if (active && res.success && res.data) {
          setSetupStatus(res.data);
          if (res.data.needsSetup) {
            setMode('signup');
          }
        }
      } catch {
        // Default to standard sign-in view
      } finally {
        if (active) setCheckingSetup(false);
      }
    }

    init();
    return () => {
      active = false;
    };
  }, [router, searchParams]);

  const handleModeSwitch = (nextMode: 'login' | 'signup') => {
    setMode(nextMode);
    setError(null);
  };

  const handleLoginSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);

    if (!email.trim() || !password) {
      setError('Please enter both your email and password.');
      return;
    }

    setLoading(true);
    const res = await authService.login({ email, password }, true);
    setLoading(false);

    if (res.success && res.user) {
      if (res.user.role !== 'ADMIN') {
        await authService.logout();
        setError(
          'Access denied: this login belongs to a customer account, not a Studio Owner account.'
        );
        return;
      }

      const redirectUrl = searchParams.get('returnUrl') || '/admin';
      router.push(redirectUrl);
    } else {
      setError(res.error || 'That email or password did not match. Please try again.');
    }
  };

  const handleSignupSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);

    const requiresInviteCode = setupStatus.signupCodeConfigured || !setupStatus.needsSetup;

    if (requiresInviteCode && !inviteCode.trim()) {
      setError('Please enter the Owner Invite Code.');
      return;
    }
    if (!ownerName.trim()) {
      setError('Please enter your name.');
      return;
    }
    if (!ownerEmail.trim() || !ownerEmail.includes('@')) {
      setError('Please enter a valid email address.');
      return;
    }
    if (ownerPassword.length < 8) {
      setError('Please pick a password with at least 8 characters.');
      return;
    }
    if (ownerPassword !== ownerConfirmPassword) {
      setError('Your two passwords do not match. Please type them again.');
      return;
    }

    setLoading(true);
    const res = await apiClient.post<{ user: any }>('/api/admin/setup', {
      inviteCode: inviteCode.trim(),
      name: ownerName.trim(),
      email: ownerEmail.trim().toLowerCase(),
      phone: ownerPhone.trim(),
      password: ownerPassword,
    });
    setLoading(false);

    if (res.success && res.data?.user) {
      authService.setSessionUser(res.data.user, true);
      router.push('/admin');
    } else {
      setError(res.error || 'Could not create your admin account. Please check your invite code and try again.');
    }
  };

  const fillStarterCredentials = () => {
    setEmail('admin@claypresso.com');
    setPassword('AdminPassword123!');
    setError(null);
  };

  if (checkingSetup) {
    return (
      <div
        style={{
          minHeight: '100vh',
          backgroundColor: '#231711',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          color: '#F6D9C8',
          fontFamily: 'var(--font-body)',
        }}
      >
        Opening your Claypresso Studio...
      </div>
    );
  }

  const signupAllowed = setupStatus.needsSetup || setupStatus.signupCodeConfigured;
  const requiresInviteCode = setupStatus.signupCodeConfigured || !setupStatus.needsSetup;

  return (
    <div
      style={{
        minHeight: '100vh',
        backgroundColor: '#231711',
        backgroundImage:
          'radial-gradient(ellipse at top, rgba(141, 90, 60, 0.28) 0%, rgba(35, 23, 17, 1) 70%)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        padding: '32px 16px',
        position: 'relative',
        overflow: 'hidden',
        fontFamily: 'var(--font-body)',
      }}
    >
      <div
        style={{
          position: 'relative',
          width: '100%',
          maxWidth: '480px',
          backgroundColor: '#2F2018',
          borderRadius: '26px',
          border: '1.5px solid rgba(232, 220, 209, 0.16)',
          boxShadow: '0 24px 60px rgba(0, 0, 0, 0.5), inset 1px 1px 2px rgba(255, 255, 255, 0.08)',
          padding: '42px 34px',
          zIndex: 2,
        }}
      >
        {/* Top Peach Washi Tape */}
        <div
          style={{
            position: 'absolute',
            top: '-12px',
            left: '50%',
            transform: 'translateX(-50%) rotate(1deg)',
            width: '100px',
            height: '24px',
            backgroundColor: 'rgba(246, 217, 200, 0.85)',
            boxShadow: '0 2px 4px rgba(0, 0, 0, 0.2)',
            borderLeft: '2px dashed rgba(255, 255, 255, 0.6)',
            borderRight: '2px dashed rgba(255, 255, 255, 0.6)',
            pointerEvents: 'none',
          }}
          aria-hidden="true"
        />

        {/* Brand Header */}
        <div style={{ textAlign: 'center', marginBottom: '22px' }}>
          <div
            style={{
              display: 'inline-flex',
              alignItems: 'center',
              gap: 6,
              padding: '5px 14px',
              borderRadius: '999px',
              backgroundColor: 'rgba(235, 122, 102, 0.18)',
              border: '1px solid rgba(235, 122, 102, 0.35)',
              color: '#F6D9C8',
              fontSize: '11px',
              fontWeight: 800,
              letterSpacing: '0.12em',
              textTransform: 'uppercase',
              marginBottom: '14px',
            }}
          >
            <Sparkles size={12} color="#EB7A66" />
            <span>Private Studio Owner Portal</span>
          </div>

          <div style={{ marginBottom: '12px', display: 'flex', justifyContent: 'center' }}>
            <Image
              src="/images/logo-light.png"
              alt="Claypresso"
              width={160}
              height={48}
              style={{ height: '40px', width: 'auto', objectFit: 'contain' }}
              priority
            />
          </div>

          <h1
            style={{
              fontFamily: 'var(--font-display)',
              fontSize: '25px',
              fontWeight: 600,
              color: '#FFF6EE',
              margin: '0 0 6px 0',
              letterSpacing: '-0.02em',
            }}
          >
            {mode === 'signup' ? 'Create Admin Account' : 'Studio Owner Sign In'}
          </h1>
          <p style={{ fontSize: '13px', color: '#D4C9BC', margin: 0, lineHeight: 1.5 }}>
            {mode === 'signup'
              ? 'Protected owner sign-up. Regular customers cannot create an admin account.'
              : 'Sign in with your Studio Owner credentials to manage your shop.'}
          </p>
        </div>

        {/* Sign In / Sign Up Tabs */}
        <div
          role="tablist"
          style={{
            display: 'grid',
            gridTemplateColumns: '1fr 1fr',
            gap: '6px',
            padding: '5px',
            borderRadius: '999px',
            backgroundColor: '#221611',
            border: '1px solid rgba(232, 220, 209, 0.14)',
            marginBottom: '20px',
          }}
        >
          <button
            type="button"
            role="tab"
            aria-selected={mode === 'login'}
            onClick={() => handleModeSwitch('login')}
            style={{
              height: '38px',
              borderRadius: '999px',
              border: 'none',
              fontSize: '13px',
              fontWeight: 700,
              cursor: 'pointer',
              backgroundColor: mode === 'login' ? '#EB7A66' : 'transparent',
              color: mode === 'login' ? '#FFFFFF' : '#D4C9BC',
              transition: 'all 150ms ease',
            }}
          >
            Sign In
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={mode === 'signup'}
            onClick={() => handleModeSwitch('signup')}
            style={{
              height: '38px',
              borderRadius: '999px',
              border: 'none',
              fontSize: '13px',
              fontWeight: 700,
              cursor: 'pointer',
              backgroundColor: mode === 'signup' ? '#EB7A66' : 'transparent',
              color: mode === 'signup' ? '#FFFFFF' : '#D4C9BC',
              transition: 'all 150ms ease',
            }}
          >
            Create Account
          </button>
        </div>

        {/* Error Notification */}
        {error && (
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: 10,
              padding: '11px 14px',
              borderRadius: '12px',
              backgroundColor: 'rgba(169, 76, 69, 0.25)',
              border: '1px solid #A94C45',
              color: '#F8B4AF',
              fontSize: '13px',
              marginBottom: '18px',
              lineHeight: 1.45,
            }}
          >
            <ShieldAlert size={18} color="#F8B4AF" style={{ flexShrink: 0 }} />
            <span>{error}</span>
          </div>
        )}

        {mode === 'signup' ? (
          signupAllowed ? (
            /* =================================================================
               ADMIN SIGN UP (Protected by ADMIN_SIGNUP_CODE or one-time setup)
               ================================================================= */
            <form onSubmit={handleSignupSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
              {requiresInviteCode && (
                <div>
                  <label htmlFor="admin-invite-code" style={labelStyle}>
                    Owner Invite Code *
                  </label>
                  <div style={{ position: 'relative', display: 'flex', alignItems: 'center' }}>
                    <KeyRound
                      size={16}
                      color="#EB7A66"
                      style={{ position: 'absolute', left: 14, pointerEvents: 'none' }}
                    />
                    <input
                      id="admin-invite-code"
                      type="password"
                      required
                      value={inviteCode}
                      onChange={(e) => setInviteCode(e.target.value)}
                      placeholder="Enter your private owner invite code"
                      autoComplete="off"
                      style={{
                        ...inputStyle,
                        borderColor: 'rgba(235, 122, 102, 0.45)',
                      }}
                    />
                  </div>
                </div>
              )}

              <div>
                <label htmlFor="setup-name" style={labelStyle}>
                  Your Full Name *
                </label>
                <div style={{ position: 'relative', display: 'flex', alignItems: 'center' }}>
                  <UserIcon size={16} color="#C4B5A5" style={{ position: 'absolute', left: 14, pointerEvents: 'none' }} />
                  <input
                    id="setup-name"
                    type="text"
                    required
                    value={ownerName}
                    onChange={(e) => setOwnerName(e.target.value)}
                    placeholder="e.g. Ananya Rao"
                    style={inputStyle}
                  />
                </div>
              </div>

              <div>
                <label htmlFor="setup-email" style={labelStyle}>
                  Owner Email *
                </label>
                <div style={{ position: 'relative', display: 'flex', alignItems: 'center' }}>
                  <Mail size={16} color="#C4B5A5" style={{ position: 'absolute', left: 14, pointerEvents: 'none' }} />
                  <input
                    id="setup-email"
                    type="email"
                    required
                    value={ownerEmail}
                    onChange={(e) => setOwnerEmail(e.target.value)}
                    placeholder="you@claypresso.com"
                    autoComplete="email"
                    style={inputStyle}
                  />
                </div>
              </div>

              <div>
                <label htmlFor="setup-phone" style={labelStyle}>
                  Phone / WhatsApp (Optional)
                </label>
                <div style={{ position: 'relative', display: 'flex', alignItems: 'center' }}>
                  <Phone size={16} color="#C4B5A5" style={{ position: 'absolute', left: 14, pointerEvents: 'none' }} />
                  <input
                    id="setup-phone"
                    type="tel"
                    value={ownerPhone}
                    onChange={(e) => setOwnerPhone(e.target.value)}
                    placeholder="+91 98765 43210"
                    style={inputStyle}
                  />
                </div>
              </div>

              <div>
                <label htmlFor="setup-password" style={labelStyle}>
                  Password (8+ characters) *
                </label>
                <div style={{ position: 'relative', display: 'flex', alignItems: 'center' }}>
                  <Lock size={16} color="#C4B5A5" style={{ position: 'absolute', left: 14, pointerEvents: 'none' }} />
                  <input
                    id="setup-password"
                    type={showSetupPassword ? 'text' : 'password'}
                    required
                    value={ownerPassword}
                    onChange={(e) => setOwnerPassword(e.target.value)}
                    placeholder="Create a strong password"
                    autoComplete="new-password"
                    style={{ ...inputStyle, paddingRight: '42px' }}
                  />
                  <button
                    type="button"
                    onClick={() => setShowSetupPassword((prev) => !prev)}
                    style={{
                      position: 'absolute',
                      right: 12,
                      background: 'none',
                      border: 'none',
                      padding: 6,
                      color: '#C4B5A5',
                      cursor: 'pointer',
                    }}
                    aria-label={showSetupPassword ? 'Hide password' : 'Show password'}
                  >
                    {showSetupPassword ? <EyeOff size={16} /> : <Eye size={16} />}
                  </button>
                </div>
              </div>

              <div>
                <label htmlFor="setup-confirm" style={labelStyle}>
                  Confirm Password *
                </label>
                <div style={{ position: 'relative', display: 'flex', alignItems: 'center' }}>
                  <CheckCircle2 size={16} color="#C4B5A5" style={{ position: 'absolute', left: 14, pointerEvents: 'none' }} />
                  <input
                    id="setup-confirm"
                    type={showSetupPassword ? 'text' : 'password'}
                    required
                    value={ownerConfirmPassword}
                    onChange={(e) => setOwnerConfirmPassword(e.target.value)}
                    placeholder="Repeat your password"
                    autoComplete="new-password"
                    style={inputStyle}
                  />
                </div>
              </div>

              <button
                type="submit"
                disabled={loading}
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  gap: 8,
                  height: '48px',
                  marginTop: '6px',
                  backgroundColor: '#EB7A66',
                  color: '#FFFFFF',
                  border: 'none',
                  borderRadius: '999px',
                  fontSize: '14.5px',
                  fontWeight: 800,
                  cursor: loading ? 'not-allowed' : 'pointer',
                  boxShadow: '0 8px 24px rgba(235, 122, 102, 0.35)',
                }}
              >
                {loading ? (
                  <span>Creating Admin Account...</span>
                ) : (
                  <>
                    <span>Create Admin Account &amp; Enter</span>
                    <ArrowRight size={16} />
                  </>
                )}
              </button>
            </form>
          ) : (
            /* Admin Sign Up locked because ADMIN_SIGNUP_CODE isn't set and an admin already exists */
            <div
              style={{
                padding: '20px 18px',
                borderRadius: '16px',
                backgroundColor: 'rgba(255, 255, 255, 0.04)',
                border: '1px solid rgba(232, 220, 209, 0.16)',
                color: '#E7DCD1',
                fontSize: '13px',
                lineHeight: 1.6,
                textAlign: 'center',
              }}
            >
              <ShieldCheck size={32} color="#EB7A66" style={{ margin: '0 auto 10px' }} />
              <div style={{ fontWeight: 700, fontSize: '15px', color: '#FFF6EE', marginBottom: 8 }}>
                Admin Sign-Up Is Locked
              </div>
              <p style={{ margin: '0 0 12px 0' }}>
                For security, shoppers cannot create admin accounts here. To create a new owner account:
              </p>
              <div style={{ textAlign: 'left', fontSize: '12.5px', color: '#D4C9BC', display: 'flex', flexDirection: 'column', gap: 8 }}>
                <div>
                  • <strong>Already have an owner login?</strong> Sign in and add co-owners in <strong>Settings → Studio Team</strong>.
                </div>
                <div>
                  • <strong>Enable invite-code sign-up:</strong> Set <code>ADMIN_SIGNUP_CODE</code> in the server <code>.env</code> file and restart the app.
                </div>
              </div>
              <button
                type="button"
                onClick={() => handleModeSwitch('login')}
                style={{
                  marginTop: 16,
                  padding: '9px 20px',
                  borderRadius: '999px',
                  border: 'none',
                  backgroundColor: '#EB7A66',
                  color: '#FFFFFF',
                  fontSize: '13px',
                  fontWeight: 700,
                  cursor: 'pointer',
                }}
              >
                Back to Sign In
              </button>
            </div>
          )
        ) : (
          /* =================================================================
             STANDARD OWNER SIGN IN
             ================================================================= */
          <form onSubmit={handleLoginSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
            <div>
              <label htmlFor="admin-email" style={labelStyle}>
                Owner Email
              </label>
              <div style={{ position: 'relative', display: 'flex', alignItems: 'center' }}>
                <Mail
                  size={16}
                  color="#C4B5A5"
                  style={{ position: 'absolute', left: 14, pointerEvents: 'none', opacity: 0.8 }}
                />
                <input
                  id="admin-email"
                  type="email"
                  required
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="you@claypresso.com"
                  autoComplete="email"
                  style={inputStyle}
                />
              </div>
            </div>

            <div>
              <label htmlFor="admin-password" style={labelStyle}>
                Password
              </label>
              <div style={{ position: 'relative', display: 'flex', alignItems: 'center' }}>
                <Lock
                  size={16}
                  color="#C4B5A5"
                  style={{ position: 'absolute', left: 14, pointerEvents: 'none', opacity: 0.8 }}
                />
                <input
                  id="admin-password"
                  type={showPassword ? 'text' : 'password'}
                  required
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="Enter your password"
                  autoComplete="current-password"
                  style={{ ...inputStyle, paddingRight: '42px' }}
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((prev) => !prev)}
                  style={{
                    position: 'absolute',
                    right: 12,
                    background: 'none',
                    border: 'none',
                    padding: 6,
                    color: '#C4B5A5',
                    cursor: 'pointer',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                  }}
                  aria-label={showPassword ? 'Hide password' : 'Show password'}
                >
                  {showPassword ? <EyeOff size={16} /> : <Eye size={16} />}
                </button>
              </div>
            </div>

            {/* Starter button shown ONLY in local dev when default seeded admin is still active */}
            {setupStatus.isLocalDev && setupStatus.hasDefaultStarter && (
              <button
                type="button"
                onClick={fillStarterCredentials}
                style={{
                  display: 'inline-flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  gap: 6,
                  fontSize: '12px',
                  fontWeight: 700,
                  color: '#F6D9C8',
                  background: 'rgba(235, 122, 102, 0.14)',
                  border: '1px dashed rgba(235, 122, 102, 0.45)',
                  borderRadius: '999px',
                  padding: '8px 16px',
                  cursor: 'pointer',
                  alignSelf: 'center',
                }}
              >
                <span>✦ 1-Tap Starter Owner Sign-In</span>
              </button>
            )}

            <button
              type="submit"
              disabled={loading}
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                gap: 8,
                height: '48px',
                marginTop: '4px',
                backgroundColor: '#EB7A66',
                color: '#FFFFFF',
                border: 'none',
                borderRadius: '999px',
                fontSize: '14.5px',
                fontWeight: 800,
                cursor: loading ? 'not-allowed' : 'pointer',
                boxShadow: '0 8px 24px rgba(235, 122, 102, 0.35)',
              }}
            >
              {loading ? (
                <span>Signing you in...</span>
              ) : (
                <>
                  <span>Open My Studio Dashboard</span>
                  <ArrowRight size={16} />
                </>
              )}
            </button>

            {/* Plain-English help accordion */}
            <div
              style={{
                backgroundColor: 'rgba(255, 255, 255, 0.04)',
                border: '1px solid rgba(255, 255, 255, 0.1)',
                borderRadius: '14px',
                overflow: 'hidden',
              }}
            >
              <button
                type="button"
                onClick={() => setShowHelp((prev) => !prev)}
                style={{
                  width: '100%',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  padding: '11px 14px',
                  background: 'none',
                  border: 'none',
                  color: '#E7DCD1',
                  fontSize: '12.5px',
                  fontWeight: 600,
                  cursor: 'pointer',
                }}
              >
                <span style={{ display: 'inline-flex', alignItems: 'center', gap: 7 }}>
                  <HelpCircle size={15} color="#EB7A66" />
                  How do I change my login or add a helper?
                </span>
                {showHelp ? <ChevronUp size={15} /> : <ChevronDown size={15} />}
              </button>
              {showHelp && (
                <div
                  style={{
                    padding: '0 14px 14px',
                    fontSize: '12.5px',
                    color: '#D4C9BC',
                    lineHeight: 1.6,
                  }}
                >
                  Sign in once, then go to <strong>Settings → My Owner Account</strong> to change your personal email/password, or add a co-owner/helper account under <strong>Studio Team</strong>.
                </div>
              )}
            </div>
          </form>
        )}

        {/* Back to storefront */}
        <div
          style={{
            marginTop: '22px',
            borderTop: '1px solid rgba(255, 255, 255, 0.08)',
            paddingTop: '16px',
            textAlign: 'center',
            fontSize: '12.5px',
          }}
        >
          <Link href="/" style={{ color: '#D4C9BC', textDecoration: 'none', fontWeight: 500 }}>
            ← Return to Storefront
          </Link>
        </div>
      </div>
    </div>
  );
}

export default function AdminLoginPage() {
  return (
    <Suspense
      fallback={
        <div
          style={{
            minHeight: '100vh',
            backgroundColor: '#231711',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            color: '#F6D9C8',
          }}
        >
          Loading Studio Portal...
        </div>
      }
    >
      <AdminLoginForm />
    </Suspense>
  );
}
