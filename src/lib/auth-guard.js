import { supabase } from './supabase.js';

const ROLE_HOME = {
  pelapor: '/index.html',
  teknisi: '/teknisi.html',
  admin_ga: '/admin/monitoring.html',
};

/**
 * Mengubah NIM / ID Pegawai menjadi email internal Supabase Auth.
 * @param {string} nimNip
 * @returns {string}
 */
export function nimToEmail(nimNip) {
  const clean = String(nimNip || '')
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9._-]/g, '');
  return `${clean}@cwe.local`;
}

/**
 * Menentukan halaman tujuan berdasarkan role pengguna.
 * @param {string} role
 * @returns {string}
 */
export function getHomePathForRole(role) {
  return ROLE_HOME[role] || '/index.html';
}

/**
 * Mengambil session + profil pengguna saat ini.
 * @returns {Promise<{ user: object, profile: object } | null>}
 */
export async function getCurrentSessionProfile() {
  const { data: { session }, error: sessionErr } = await supabase.auth.getSession();
  if (sessionErr || !session?.user) return null;

  const { data: profile, error: profErr } = await supabase
    .from('users_profile')
    .select('*')
    .eq('id', session.user.id)
    .single();

  if (profErr || !profile) return null;
  return { user: session.user, profile };
}

/**
 * Melindungi halaman agar hanya bisa diakses oleh role tertentu.
 * @param {string[]} allowedRoles
 * @returns {Promise<{ user: object, profile: object } | null>}
 */
export async function requireRole(allowedRoles = []) {
  const current = await getCurrentSessionProfile();
  if (!current) {
    window.location.href = '/masuk-akun.html';
    return null;
  }

  if (allowedRoles.length > 0 && !allowedRoles.includes(current.profile.role)) {
    window.location.href = getHomePathForRole(current.profile.role);
    return null;
  }

  applyComfortMode(
    current.profile.comfort_mode ||
      current.profile.role === 'admin_ga' ||
      current.profile.role === 'teknisi'
  );

  return current;
}

/**
 * Menerapkan atau menonaktifkan Comfort Mode pada body.
 * @param {boolean} enabled
 */
export function applyComfortMode(enabled) {
  document.body.classList.toggle('comfort-mode', Boolean(enabled));
}

/**
 * Keluar dari sesi Supabase dan arahkan ke halaman login.
 */
export async function signOutAndRedirect() {
  await supabase.auth.signOut();
  window.location.href = '/masuk-akun.html';
}
