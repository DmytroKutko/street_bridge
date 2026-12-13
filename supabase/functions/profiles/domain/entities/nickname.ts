/** Registered nickname format: 3-16 latin letters, digits or underscores. */
export const NICKNAME_PATTERN = /^[A-Za-z0-9_]{3,16}$/;

/** Prefixes reserved for anonymous guests and bot seats (case-insensitive). */
export const RESERVED_NICKNAME_PREFIX = /^(guest|bot)_/i;

/** Outcome of normalizing a raw nickname candidate. */
export type NicknameCheck =
  | { readonly valid: true; readonly displayName: string }
  | { readonly valid: false; readonly displayName: string };

/**
 * Trims and validates a nickname candidate. Mirrors the
 * `profiles_display_name_check` constraint so invalid names never reach SQL.
 */
export function normalizeNickname(raw: string): NicknameCheck {
  const displayName = raw.trim();
  const valid = NICKNAME_PATTERN.test(displayName) &&
    !RESERVED_NICKNAME_PREFIX.test(displayName);
  return { valid, displayName };
}

/** Case-insensitive nickname equality, matching the `lower(display_name)` unique index. */
export function sameNickname(a: string, b: string): boolean {
  return a.toLowerCase() === b.toLowerCase();
}
