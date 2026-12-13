/**
 * Server bot seat identity. Bots have no Firebase profile: `table_players`
 * stores them with `user_id = null`, `is_bot = true` and a 4-digit
 * `bot_code`; the domain addresses them by a synthetic `bot:XXXX` id, which
 * can never collide with a Firebase UID (those never contain `:`).
 */
export const BOT_USER_ID_PREFIX = "bot:";
export const BOT_DISPLAY_NAME_PREFIX = "Bot_";
const BOT_CODE_PATTERN = /^[0-9]{4}$/;

export function botUserId(botCode: string): string {
  return `${BOT_USER_ID_PREFIX}${botCode}`;
}

export function botDisplayName(botCode: string): string {
  return `${BOT_DISPLAY_NAME_PREFIX}${botCode}`;
}

export function isBotUserId(userId: string): boolean {
  return userId.startsWith(BOT_USER_ID_PREFIX);
}

/** Extracts the 4-digit code from a `bot:XXXX` id, or `null` for humans. */
export function botCodeFromUserId(userId: string): string | null {
  if (!isBotUserId(userId)) return null;
  const code = userId.slice(BOT_USER_ID_PREFIX.length);
  return BOT_CODE_PATTERN.test(code) ? code : null;
}

/**
 * Picks a random 4-digit bot code not used by `takenCodes` (unique per table).
 * `random` is injectable for deterministic tests.
 */
export function pickFreeBotCode(
  takenCodes: ReadonlySet<string>,
  random: () => number = Math.random,
): string {
  for (let attempt = 0; attempt < 32; attempt++) {
    const code = Math.floor(random() * 10000).toString().padStart(4, "0");
    if (!takenCodes.has(code)) return code;
  }
  for (let n = 0; n < 10000; n++) {
    const code = n.toString().padStart(4, "0");
    if (!takenCodes.has(code)) return code;
  }
  throw new Error("No free bot code left.");
}

/** Identity columns of a `public.table_players` row. */
export interface TablePlayerIdentityRow {
  readonly user_id: string | null;
  readonly is_bot: boolean;
  readonly bot_code: string | null;
}

/** Domain seat id: the Firebase UID for humans, `bot:XXXX` for bots. */
export function seatUserIdFromRow(row: TablePlayerIdentityRow): string {
  if (row.is_bot || row.user_id === null) {
    return botUserId(row.bot_code ?? "0000");
  }
  return row.user_id;
}

/** Display name: `Bot_XXXX` for bots, the profile name (or UID) for humans. */
export function seatDisplayNameFromRow(
  row: TablePlayerIdentityRow,
  displayNameByUserId: ReadonlyMap<string, string>,
): string {
  if (row.is_bot || row.user_id === null) {
    return botDisplayName(row.bot_code ?? "0000");
  }
  return displayNameByUserId.get(row.user_id) ?? row.user_id;
}

/** Firebase UIDs of the human rows (profile lookups skip bots). */
export function humanUserIdsFromRows(
  rows: readonly TablePlayerIdentityRow[],
): string[] {
  const ids: string[] = [];
  for (const row of rows) {
    if (!row.is_bot && row.user_id !== null) ids.push(row.user_id);
  }
  return ids;
}
