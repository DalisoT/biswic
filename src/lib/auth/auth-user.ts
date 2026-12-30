/**
 * The shape of the signed-in user the app passes around, and the mapping from
 * a public."User" row to it.
 * ----------------------------------------------------------------------------
 * Kept free of Next.js, Supabase and Prisma imports so it can be unit tested.
 *
 * isActive is part of the row because a deactivated member used to keep a
 * working session: it was only checked at sign-in, and getUser() never read it.
 */

export interface AuthUserRow {
  id: string;
  serviceNumber: string;
  role: string;
  email: string | null;
  fullName: string;
  isAdmin: boolean;
  lastPasswordChangedAt: Date | null;
  isActive: boolean;
}

export interface AuthUser {
  id: string;
  serviceNumber: string;
  role: string;
  email: string;
  fullName: string;
  isAdmin: boolean;
  lastPasswordChangedAt: Date | null;
}

export function toAuthUser(row: AuthUserRow | null, authEmail?: string | null): AuthUser | null {
  if (!row || !row.isActive) return null;
  return {
    id: row.id,
    serviceNumber: row.serviceNumber,
    role: row.role,
    email: row.email ?? authEmail ?? '',
    fullName: row.fullName,
    isAdmin: row.isAdmin,
    lastPasswordChangedAt: row.lastPasswordChangedAt,
  };
}
