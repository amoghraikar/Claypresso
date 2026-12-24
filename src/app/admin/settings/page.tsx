'use client';

import React, { useState, useEffect } from 'react';
import {
  Save,
  Store,
  Truck,
  Clock,
  CheckCircle2,
  AlertCircle,
  KeyRound,
  Users,
  UserPlus,
  Trash2,
  Eye,
  EyeOff,
} from 'lucide-react';
import { apiClient } from '@/services/apiClient';
import { authService } from '@/services/authService';
import styles from './settings.module.css';

interface TeamAdmin {
  id: string;
  name: string;
  email: string;
  phone?: string | null;
  role: string;
  createdAt: string;
}

export default function AdminSettingsPage() {
  const [loading, setLoading] = useState(true);

  // Store Settings state
  const [savingStore, setSavingStore] = useState(false);
  const [storeMessage, setStoreMessage] = useState<{ text: string; isError?: boolean } | null>(null);
  const [storeName, setStoreName] = useState('Claypresso');
  const [supportEmail, setSupportEmail] = useState('hello@claypresso.com');
  const [supportPhone, setSupportPhone] = useState('+91 98765 43210');
  const [instagramUrl, setInstagramUrl] = useState('https://instagram.com/claypresso');
  const [operatingStatus, setOperatingStatus] = useState('ACCEPTING_ORDERS');
  const [freeShippingThreshold, setFreeShippingThreshold] = useState('500');
  const [standardShippingRate, setStandardShippingRate] = useState('60');
  const [shippingTerritory, setShippingTerritory] = useState('India (Domestic Only)');
  const [defaultProductionDays, setDefaultProductionDays] = useState('3-5 business days');
  const [announcementText, setAnnouncementText] = useState(
    'Free shipping across India on orders above ₹500 • Handcrafted with love'
  );

  // Owner Account state
  const [currentAdminId, setCurrentAdminId] = useState('');
  const [isDefaultEmail, setIsDefaultEmail] = useState(false);
  const [ownerName, setOwnerName] = useState('');
  const [ownerEmail, setOwnerEmail] = useState('');
  const [ownerPhone, setOwnerPhone] = useState('');
  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [showPasswords, setShowPasswords] = useState(false);
  const [savingAccount, setSavingAccount] = useState(false);
  const [accountMessage, setAccountMessage] = useState<{ text: string; isError?: boolean } | null>(null);

  // Team / Co-Owners state
  const [team, setTeam] = useState<TeamAdmin[]>([]);
  const [showAddTeamForm, setShowAddTeamForm] = useState(false);
  const [teamName, setTeamName] = useState('');
  const [teamEmail, setTeamEmail] = useState('');
  const [teamPhone, setTeamPhone] = useState('');
  const [teamPassword, setTeamPassword] = useState('');
  const [addingTeam, setAddingTeam] = useState(false);
  const [teamMessage, setTeamMessage] = useState<{ text: string; isError?: boolean } | null>(null);

  useEffect(() => {
    async function loadAll() {
      setLoading(true);
      const [settingsRes, accountRes, teamRes] = await Promise.all([
        apiClient.get<Record<string, string>>('/api/admin/settings'),
        apiClient.get<any>('/api/admin/account'),
        apiClient.get<TeamAdmin[]>('/api/admin/team'),
      ]);

      if (settingsRes.success && settingsRes.data) {
        const s = settingsRes.data;
        if (s.store_name) setStoreName(s.store_name);
        if (s.support_email) setSupportEmail(s.support_email);
        if (s.support_phone) setSupportPhone(s.support_phone);
        if (s.instagram_url) setInstagramUrl(s.instagram_url);
        if (s.operating_status) setOperatingStatus(s.operating_status);
        if (s.free_shipping_threshold) setFreeShippingThreshold(s.free_shipping_threshold);
        if (s.standard_shipping_rate || s.standard_shipping_fee) {
          setStandardShippingRate(s.standard_shipping_rate || s.standard_shipping_fee);
        }
        if (s.shipping_territory) setShippingTerritory(s.shipping_territory);
        if (s.default_production_days) setDefaultProductionDays(s.default_production_days);
        if (s.announcement_text) setAnnouncementText(s.announcement_text);
      }

      if (accountRes.success && accountRes.data) {
        setCurrentAdminId(accountRes.data.id);
        setOwnerName(accountRes.data.name || '');
        setOwnerEmail(accountRes.data.email || '');
        setOwnerPhone(accountRes.data.phone || '');
        setIsDefaultEmail(Boolean(accountRes.data.isDefaultEmail));
      }

      if (teamRes.success && Array.isArray(teamRes.data)) {
        setTeam(teamRes.data);
      }

      setLoading(false);
    }

    loadAll();
  }, []);

  const handleSaveAccount = async (e: React.FormEvent) => {
    e.preventDefault();
    setAccountMessage(null);
    setSavingAccount(true);

    const res = await apiClient.patch<any>('/api/admin/account', {
      name: ownerName.trim(),
      email: ownerEmail.trim().toLowerCase(),
      phone: ownerPhone.trim(),
      currentPassword: currentPassword || undefined,
      newPassword: newPassword || undefined,
    });

    setSavingAccount(false);

    if (res.success && res.data) {
      if (res.data.user) {
        authService.setSessionUser(res.data.user, true);
      }
      if (res.data.account) {
        setIsDefaultEmail(Boolean(res.data.account.isDefaultEmail));
        setTeam((prev) =>
          prev.map((member) =>
            member.id === res.data.account.id
              ? {
                  ...member,
                  name: res.data.account.name,
                  email: res.data.account.email,
                  phone: res.data.account.phone,
                }
              : member
          )
        );
      }
      setCurrentPassword('');
      setNewPassword('');
      setAccountMessage({ text: res.data.message || 'Your owner login has been updated!' });
    } else {
      setAccountMessage({ text: res.error || 'Could not update your account.', isError: true });
    }
  };

  const handleAddTeamAdmin = async (e: React.FormEvent) => {
    e.preventDefault();
    setTeamMessage(null);
    setAddingTeam(true);

    const res = await apiClient.post<TeamAdmin>('/api/admin/team', {
      name: teamName.trim(),
      email: teamEmail.trim().toLowerCase(),
      phone: teamPhone.trim(),
      password: teamPassword,
    });

    setAddingTeam(false);

    if (res.success && res.data) {
      setTeam((prev) => [...prev, res.data as TeamAdmin]);
      setTeamName('');
      setTeamEmail('');
      setTeamPhone('');
      setTeamPassword('');
      setShowAddTeamForm(false);
      setTeamMessage({
        text: `${res.data.name} can now sign in at the Studio Owner Portal with ${res.data.email}.`,
      });
    } else {
      setTeamMessage({ text: res.error || 'Could not add team account.', isError: true });
    }
  };

  const handleRemoveTeamAdmin = async (member: TeamAdmin) => {
    if (!window.confirm(`Remove studio owner access for ${member.name} (${member.email})?`)) {
      return;
    }

    setTeamMessage(null);
    const res = await apiClient.delete<any>(`/api/admin/team/${member.id}`);
    if (res.success) {
      setTeam((prev) => prev.filter((m) => m.id !== member.id));
      setTeamMessage({ text: `Removed studio access for ${member.name}.` });
    } else {
      setTeamMessage({ text: res.error || 'Could not remove team account.', isError: true });
    }
  };

  const handleSaveStore = async (e: React.FormEvent) => {
    e.preventDefault();
    setSavingStore(true);
    setStoreMessage(null);

    const payload = {
      store_name: storeName,
      support_email: supportEmail,
      support_phone: supportPhone,
      instagram_url: instagramUrl,
      operating_status: operatingStatus,
      free_shipping_threshold: freeShippingThreshold,
      standard_shipping_rate: standardShippingRate,
      shipping_territory: shippingTerritory,
      default_production_days: defaultProductionDays,
      announcement_text: announcementText,
    };

    const res = await apiClient.post<any>('/api/admin/settings', payload);
    setSavingStore(false);

    if (res.success) {
      setStoreMessage({ text: 'Store settings saved successfully!' });
      setTimeout(() => setStoreMessage(null), 4000);
    } else {
      setStoreMessage({ text: res.error || 'Failed to save settings', isError: true });
    }
  };

  if (loading) {
    return <div className={styles.loadingContainer}>Loading your studio settings...</div>;
  }

  return (
    <div className={styles.wrapper}>
      <div className={styles.pageHeader}>
        <div>
          <h1 className={styles.pageTitle}>My Account &amp; Store Settings</h1>
          <p className={styles.pageSubtitle}>
            Manage your own owner email and password, invite helpers, and customize your shop&apos;s shipping and announcements.
          </p>
        </div>
      </div>

      {/* ================================================================
          SECTION 1: MY OWNER ACCOUNT & SIGN-IN
          ================================================================ */}
      <section id="owner-account" className={styles.card}>
        <div className={styles.cardHeader}>
          <div className={styles.cardHeaderLeft}>
            <KeyRound size={20} color="#8D5A3C" />
            <div>
              <h2 className={styles.cardTitle}>My Owner Account &amp; Sign-In</h2>
              <p className={styles.cardDesc}>
                Update your name, personal login email, or password anytime.
              </p>
            </div>
          </div>
        </div>

        {isDefaultEmail && (
          <div className={styles.starterNotice}>
            <AlertCircle size={18} style={{ flexShrink: 0 }} />
            <span>
              You&apos;re still using the starter email (<strong>admin@claypresso.com</strong>). Enter your own email and a new password below, type the current password (<code>AdminPassword123!</code>), and click Save!
            </span>
          </div>
        )}

        {accountMessage && (
          <div className={accountMessage.isError ? styles.alertError : styles.alertSuccess}>
            {accountMessage.isError ? <AlertCircle size={16} /> : <CheckCircle2 size={16} />}
            <span>{accountMessage.text}</span>
          </div>
        )}

        <form onSubmit={handleSaveAccount} style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
          <div className={styles.gridThree}>
            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Your Name</label>
              <input
                type="text"
                className={styles.input}
                value={ownerName}
                onChange={(e) => setOwnerName(e.target.value)}
                required
              />
            </div>

            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Your Login Email</label>
              <input
                type="email"
                className={styles.input}
                value={ownerEmail}
                onChange={(e) => setOwnerEmail(e.target.value)}
                required
              />
            </div>

            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Phone / WhatsApp</label>
              <input
                type="tel"
                className={styles.input}
                value={ownerPhone}
                onChange={(e) => setOwnerPhone(e.target.value)}
                placeholder="+91 98765 43210"
              />
            </div>
          </div>

          <div className={styles.gridTwo}>
            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Current Password (needed to change email or password)</label>
              <div className={styles.passwordWrap}>
                <input
                  type={showPasswords ? 'text' : 'password'}
                  className={styles.input}
                  style={{ paddingRight: 40 }}
                  value={currentPassword}
                  onChange={(e) => setCurrentPassword(e.target.value)}
                  placeholder="Enter your current password"
                  autoComplete="current-password"
                />
                <button
                  type="button"
                  className={styles.passwordToggle}
                  onClick={() => setShowPasswords((p) => !p)}
                  aria-label={showPasswords ? 'Hide passwords' : 'Show passwords'}
                >
                  {showPasswords ? <EyeOff size={16} /> : <Eye size={16} />}
                </button>
              </div>
            </div>

            <div className={styles.formGroup}>
              <label className={styles.formLabel}>New Password (leave blank to keep current)</label>
              <input
                type={showPasswords ? 'text' : 'password'}
                className={styles.input}
                value={newPassword}
                onChange={(e) => setNewPassword(e.target.value)}
                placeholder="At least 8 characters"
                autoComplete="new-password"
              />
            </div>
          </div>

          <div>
            <button type="submit" className={styles.btnAccent} disabled={savingAccount}>
              <Save size={15} />
              <span>{savingAccount ? 'Saving Login...' : 'Save My Owner Login'}</span>
            </button>
          </div>
        </form>
      </section>

      {/* ================================================================
          SECTION 2: STUDIO TEAM / CO-OWNERS
          ================================================================ */}
      <section id="studio-team" className={styles.card}>
        <div className={styles.cardHeader}>
          <div className={styles.cardHeaderLeft}>
            <Users size={20} color="#8D5A3C" />
            <div>
              <h2 className={styles.cardTitle}>Studio Team &amp; Co-Owners</h2>
              <p className={styles.cardDesc}>
                Give a partner, family member, or studio helper their own login to help run Claypresso.
              </p>
            </div>
          </div>
          <button
            type="button"
            className={styles.btnPrimary}
            onClick={() => setShowAddTeamForm((prev) => !prev)}
          >
            <UserPlus size={15} />
            <span>{showAddTeamForm ? 'Cancel' : 'Add Co-Owner / Helper'}</span>
          </button>
        </div>

        {teamMessage && (
          <div className={teamMessage.isError ? styles.alertError : styles.alertSuccess}>
            {teamMessage.isError ? <AlertCircle size={16} /> : <CheckCircle2 size={16} />}
            <span>{teamMessage.text}</span>
          </div>
        )}

        <div className={styles.teamList}>
          {team.map((member) => {
            const isYou = member.id === currentAdminId;
            return (
              <div key={member.id} className={styles.teamRow}>
                <div>
                  <div className={styles.teamName}>
                    {member.name}
                    {isYou && <span className={styles.youBadge}>You</span>}
                  </div>
                  <div className={styles.teamMeta}>
                    {member.email}
                    {member.phone ? ` • ${member.phone}` : ''}
                  </div>
                </div>
                {!isYou && (
                  <button
                    type="button"
                    className={styles.btnDangerSmall}
                    onClick={() => handleRemoveTeamAdmin(member)}
                  >
                    <Trash2 size={13} />
                    <span>Remove</span>
                  </button>
                )}
              </div>
            );
          })}
        </div>

        {showAddTeamForm && (
          <form onSubmit={handleAddTeamAdmin} className={styles.addTeamBox}>
            <div className={styles.gridTwo}>
              <div className={styles.formGroup}>
                <label className={styles.formLabel}>Full Name *</label>
                <input
                  type="text"
                  className={styles.input}
                  value={teamName}
                  onChange={(e) => setTeamName(e.target.value)}
                  placeholder="e.g. Meera Nair"
                  required
                />
              </div>
              <div className={styles.formGroup}>
                <label className={styles.formLabel}>Email Address *</label>
                <input
                  type="email"
                  className={styles.input}
                  value={teamEmail}
                  onChange={(e) => setTeamEmail(e.target.value)}
                  placeholder="meera@example.com"
                  required
                />
              </div>
              <div className={styles.formGroup}>
                <label className={styles.formLabel}>Phone (Optional)</label>
                <input
                  type="tel"
                  className={styles.input}
                  value={teamPhone}
                  onChange={(e) => setTeamPhone(e.target.value)}
                  placeholder="+91 98765 43210"
                />
              </div>
              <div className={styles.formGroup}>
                <label className={styles.formLabel}>Password (8+ characters) *</label>
                <input
                  type="text"
                  className={styles.input}
                  value={teamPassword}
                  onChange={(e) => setTeamPassword(e.target.value)}
                  placeholder="Create a starter password for them"
                  required
                />
              </div>
            </div>
            <div>
              <button type="submit" className={styles.btnPrimary} disabled={addingTeam}>
                <UserPlus size={15} />
                <span>{addingTeam ? 'Creating Account...' : 'Create Studio Login'}</span>
              </button>
            </div>
          </form>
        )}
      </section>

      {/* ================================================================
          SECTION 3: STORE PROFILE, SHIPPING & ANNOUNCEMENTS
          ================================================================ */}
      <form onSubmit={handleSaveStore} style={{ display: 'flex', flexDirection: 'column', gap: 24 }}>
        {storeMessage && (
          <div className={storeMessage.isError ? styles.alertError : styles.alertSuccess}>
            {storeMessage.isError ? <AlertCircle size={16} /> : <CheckCircle2 size={16} />}
            <span>{storeMessage.text}</span>
          </div>
        )}

        <div className={styles.card}>
          <div className={styles.cardHeader}>
            <div className={styles.cardHeaderLeft}>
              <Store size={20} color="#8D5A3C" />
              <div>
                <h2 className={styles.cardTitle}>Store &amp; Studio Profile</h2>
                <p className={styles.cardDesc}>Contact info and whether your studio is taking orders.</p>
              </div>
            </div>
          </div>

          <div className={styles.gridTwo} style={{ marginBottom: 16 }}>
            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Store Name</label>
              <input
                type="text"
                className={styles.input}
                value={storeName}
                onChange={(e) => setStoreName(e.target.value)}
                required
              />
            </div>

            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Studio Status</label>
              <select
                className={styles.select}
                value={operatingStatus}
                onChange={(e) => setOperatingStatus(e.target.value)}
              >
                <option value="ACCEPTING_ORDERS">Accepting Orders (Normal Operations)</option>
                <option value="HIGH_DEMAND">High Demand (Longer Fulfillment Times)</option>
                <option value="ON_HIATUS">On Studio Break / Hiatus</option>
              </select>
            </div>
          </div>

          <div className={styles.gridThree}>
            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Support Email</label>
              <input
                type="email"
                className={styles.input}
                value={supportEmail}
                onChange={(e) => setSupportEmail(e.target.value)}
                required
              />
            </div>

            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Support Phone / WhatsApp</label>
              <input
                type="text"
                className={styles.input}
                value={supportPhone}
                onChange={(e) => setSupportPhone(e.target.value)}
              />
            </div>

            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Instagram Link</label>
              <input
                type="url"
                className={styles.input}
                value={instagramUrl}
                onChange={(e) => setInstagramUrl(e.target.value)}
              />
            </div>
          </div>
        </div>

        <div className={styles.card}>
          <div className={styles.cardHeader}>
            <div className={styles.cardHeaderLeft}>
              <Truck size={20} color="#8D5A3C" />
              <div>
                <h2 className={styles.cardTitle}>Shipping Rules</h2>
                <p className={styles.cardDesc}>Set free-shipping minimums and flat delivery charges.</p>
              </div>
            </div>
          </div>

          <div className={styles.gridThree}>
            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Free Shipping Above (₹)</label>
              <input
                type="number"
                step="1"
                className={styles.input}
                value={freeShippingThreshold}
                onChange={(e) => setFreeShippingThreshold(e.target.value)}
                required
              />
              <span className={styles.hint}>Orders at or above this amount ship free.</span>
            </div>

            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Standard Shipping Fee (₹)</label>
              <input
                type="number"
                step="1"
                className={styles.input}
                value={standardShippingRate}
                onChange={(e) => setStandardShippingRate(e.target.value)}
                required
              />
              <span className={styles.hint}>Charged below the free shipping threshold.</span>
            </div>

            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Shipping Region</label>
              <input type="text" className={styles.input} value={shippingTerritory} disabled />
              <span className={styles.hint}>Domestic India delivery only.</span>
            </div>
          </div>
        </div>

        <div className={styles.card}>
          <div className={styles.cardHeader}>
            <div className={styles.cardHeaderLeft}>
              <Clock size={20} color="#8D5A3C" />
              <div>
                <h2 className={styles.cardTitle}>Production Time &amp; Top Banner</h2>
                <p className={styles.cardDesc}>Update what shoppers see at the top of your website.</p>
              </div>
            </div>
          </div>

          <div className={styles.gridTwo}>
            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Made-to-Order Time</label>
              <input
                type="text"
                className={styles.input}
                value={defaultProductionDays}
                onChange={(e) => setDefaultProductionDays(e.target.value)}
                placeholder="e.g. 3-5 business days"
              />
            </div>

            <div className={styles.formGroup}>
              <label className={styles.formLabel}>Announcement Banner Message</label>
              <input
                type="text"
                className={styles.input}
                value={announcementText}
                onChange={(e) => setAnnouncementText(e.target.value)}
                placeholder="Message shown across the top of customer pages"
              />
            </div>
          </div>
        </div>

        <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
          <button type="submit" className={styles.btnPrimary} disabled={savingStore}>
            <Save size={16} />
            <span>{savingStore ? 'Saving Settings...' : 'Save Store Settings'}</span>
          </button>
        </div>
      </form>
    </div>
  );
}
