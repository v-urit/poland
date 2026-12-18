import fs from 'node:fs';
import path from 'node:path';

/**
 * Parses a single-slot secret bundle (JSON object or newline/semicolon-separated KEY=VALUE pairs)
 * into a plain key-value map. Never logs secret values.
 */
export function parseCombinedSecrets(rawValue) {
  const result = {};
  const trimmed = String(rawValue ?? '').trim();
  if (!trimmed) return result;

  if (trimmed.startsWith('{')) {
    try {
      const parsed = JSON.parse(trimmed);
      if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
        for (const [k, v] of Object.entries(parsed)) {
          const key = String(k).trim();
          const val = v == null ? '' : String(v).trim();
          if (key && val) {
            result[key] = val;
          }
        }
        return result;
      }
    } catch {
      // Fall through to KEY=VALUE parsing if not valid JSON
    }
  }

  for (const rawEntry of trimmed.split(/\r?\n|;/)) {
    const line = rawEntry.trim();
    if (!line || line.startsWith('#')) continue;
    const eqIdx = line.indexOf('=');
    if (eqIdx <= 0) continue;
    const key = line.slice(0, eqIdx).trim();
    let val = line.slice(eqIdx + 1).trim();
    if (
      (val.startsWith('"') && val.endsWith('"')) ||
      (val.startsWith("'") && val.endsWith("'"))
    ) {
      val = val.slice(1, -1).trim();
    }
    if (key && val) {
      result[key] = val;
    }
  }
  return result;
}

/**
 * Loads server-side `.env` files (if present) and optional single-slot `MESTRA_SECRETS`
 * into targetEnv without overwriting already-defined non-empty variables.
 */
export function loadServerEnv({ candidates = [], targetEnv = process.env } = {}) {
  const setIfMissing = (key, val) => {
    if (!key || !val) return;
    if (!String(targetEnv[key] ?? '').trim()) {
      targetEnv[key] = val;
    }
  };

  // 1. Expand single-slot MESTRA_SECRETS bundle (lets AI Studio Secrets hold all keys in 1 slot)
  const combined = parseCombinedSecrets(targetEnv.MESTRA_SECRETS);
  for (const [key, val] of Object.entries(combined)) {
    setIfMissing(key, val);
  }

  // 1b. If a JSON secret bundle was pasted into one of the MELIPAYAMAK_* slots by mistake,
  // unpack it cleanly and clear the raw JSON string from that slot unless explicitly present in the JSON.
  for (const aliasSlot of ['MELIPAYAMAK_API_KEY', 'MELIPAYAMAK_USERNAME', 'MELIPAYAMAK_PASSWORD', 'MELIPAYAMAK_BODY_ID']) {
    const rawSlot = String(targetEnv[aliasSlot] ?? '').trim();
    if (!rawSlot.startsWith('{')) continue;
    const unpacked = parseCombinedSecrets(rawSlot);
    if (Object.keys(unpacked).length === 0) continue;
    if (unpacked[aliasSlot]) {
      targetEnv[aliasSlot] = unpacked[aliasSlot];
    } else {
      delete targetEnv[aliasSlot];
    }
    for (const [key, val] of Object.entries(unpacked)) {
      if (key === aliasSlot) continue;
      setIfMissing(key, val);
    }
  }

  // 2. Load local untracked `.env` files if present on disk (e.g., VPS / local dev)
  for (const envPath of candidates) {
    if (!envPath || !fs.existsSync(envPath)) continue;
    try {
      const raw = fs.readFileSync(envPath, 'utf8');
      for (const rawLine of raw.split(/\r?\n/)) {
        const line = rawLine.trim();
        if (!line || line.startsWith('#')) continue;
        const eqIdx = line.indexOf('=');
        if (eqIdx <= 0) continue;
        const key = line.slice(0, eqIdx).trim();
        let val = line.slice(eqIdx + 1).trim();
        if (
          (val.startsWith('"') && val.endsWith('"')) ||
          (val.startsWith("'") && val.endsWith("'"))
        ) {
          val = val.slice(1, -1).trim();
        }
        setIfMissing(key, val);
      }
    } catch {
      // Ignore unreadable local .env file
    }
  }
}
