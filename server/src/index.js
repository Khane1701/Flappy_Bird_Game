// Leaderboard API for the game (Cloudflare Worker + D1). Schema: ../schema.sql.
//
//   POST /login   {name, password}                 -> {token, name, created}   signs in, or creates the account
//   POST /run                                       -> {run}                    call when a run starts
//   POST /submit  {run, mode, score, wave, duration_ms, sig}  (Bearer token)   -> board + {new_best}
//   GET  /top?mode=shooter&limit=50                 (Bearer token optional)    -> {entries, me}
//
// Anti-cheat (deterrence, not proof: the key ships inside the game):
//   - sig = HMAC-SHA256(LEADERBOARD_KEY, "run|mode|score|wave|duration_ms"), hex
//   - each run id is single use, and the server's clock from /run bounds the reported play time
//   - score and wave must be reachable in that time (MAX_SCORE_PER_SEC, MIN_SEC_PER_WAVE)
//   - /run and /login are rate limited per IP

const NAME_RE = /^[A-Za-z0-9_-]{3,12}$/;
const PBKDF2_ITERATIONS = 100000; // Workers' maximum
const LOGIN_LIMIT = 20; // attempts per IP per 10 minutes
const RUN_LIMIT = 60; // runs per IP per 10 minutes
const MAX_LIMIT = 100;

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Authorization",
  "Access-Control-Max-Age": "86400",
};

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS });
    try {
      return await route(request, env);
    } catch (e) {
      console.error(e);
      return fail(500, "Server error");
    }
  },
};

async function route(req, env) {
  const url = new URL(req.url);
  switch (`${req.method} ${url.pathname}`) {
    case "GET /top":
      return json(await board(env, url.searchParams.get("mode"), url.searchParams.get("limit"), await account(req, env)));
    case "POST /login":
      return login(req, env);
    case "POST /run":
      return newRun(req, env);
    case "POST /submit":
      return submit(req, env);
  }
  return fail(404, "Not found");
}

// --- Accounts ---------------------------------------------------------------

async function login(req, env) {
  const body = await readJson(req);
  const name = String(body.name ?? "").trim();
  const password = String(body.password ?? "");
  if (!NAME_RE.test(name)) return fail(400, "Name: 3-12 letters, digits, _ or -");
  if (password.length < 4 || password.length > 64) return fail(400, "Password: 4-64 characters");

  const ip = await ipKey(req, env);
  const now = Date.now();
  const recent = await env.DB.prepare("SELECT COUNT(*) AS n FROM login_attempts WHERE ip = ? AND at > ?")
    .bind(ip, now - 600_000).first("n");
  if (recent >= LOGIN_LIMIT) return fail(429, "Too many tries, wait a few minutes");
  await env.DB.batch([
    env.DB.prepare("INSERT INTO login_attempts (ip, at) VALUES (?, ?)").bind(ip, now),
    env.DB.prepare("DELETE FROM login_attempts WHERE at < ?").bind(now - 3600_000),
  ]);

  let acc = await env.DB.prepare("SELECT id, name, salt, hash FROM accounts WHERE name = ?").bind(name).first();
  let created = false;
  if (!acc) {
    const salt = hex(crypto.getRandomValues(new Uint8Array(16)));
    const hash = await hashPassword(password, salt);
    const res = await env.DB.prepare("INSERT OR IGNORE INTO accounts (name, salt, hash, created_at) VALUES (?, ?, ?, ?)")
      .bind(name, salt, hash, now).run();
    if (res.meta.changes !== 1) return fail(409, "Name just got taken, try again");
    acc = { id: res.meta.last_row_id, name };
    created = true;
  } else if (!equal(await hashPassword(password, acc.salt), acc.hash)) {
    return fail(401, "Wrong password (or name taken)");
  }

  const token = hex(crypto.getRandomValues(new Uint8Array(32)));
  await env.DB.prepare("INSERT INTO sessions (token_hash, account_id, created_at) VALUES (?, ?, ?)")
    .bind(await sha256(token), acc.id, now).run();
  return json({ token, name: acc.name, created });
}

// The signed-in account from "Authorization: Bearer <token>", or null.
async function account(req, env) {
  const m = (req.headers.get("Authorization") ?? "").match(/^Bearer ([0-9a-f]{64})$/);
  if (!m) return null;
  return env.DB.prepare(
    "SELECT a.id, a.name FROM sessions s JOIN accounts a ON a.id = s.account_id WHERE s.token_hash = ?"
  ).bind(await sha256(m[1])).first();
}

// --- Runs and scores --------------------------------------------------------

async function newRun(req, env) {
  const ip = await ipKey(req, env);
  const now = Date.now();
  const recent = await env.DB.prepare("SELECT COUNT(*) AS n FROM runs WHERE ip = ? AND issued_at > ?")
    .bind(ip, now - 600_000).first("n");
  if (recent >= RUN_LIMIT) return fail(429, "Slow down");
  const run = hex(crypto.getRandomValues(new Uint8Array(16)));
  await env.DB.batch([
    env.DB.prepare("INSERT INTO runs (id, ip, issued_at) VALUES (?, ?, ?)").bind(run, ip, now),
    env.DB.prepare("DELETE FROM runs WHERE issued_at < ?").bind(now - Number(env.MAX_RUN_MS) - 3600_000),
  ]);
  return json({ run });
}

async function submit(req, env) {
  const acc = await account(req, env);
  if (!acc) return fail(401, "Sign in again");
  const b = await readJson(req);
  const run = String(b.run ?? "");
  const mode = String(b.mode ?? "");
  const [score, wave, duration] = [b.score, b.wave, b.duration_ms];
  if (!/^[0-9a-f]{32}$/.test(run) || !modes(env).includes(mode) || ![score, wave, duration].every(isCount))
    return fail(400, "Bad request");

  const expected = await hmac(env.LEADERBOARD_KEY, `${run}|${mode}|${score}|${wave}|${duration}`);
  if (!equal(expected, String(b.sig ?? ""))) return fail(403, "Score rejected");

  const row = await env.DB.prepare("SELECT issued_at FROM runs WHERE id = ?").bind(run).first();
  if (!row) return fail(409, "Score rejected");
  const used = await env.DB.prepare("UPDATE runs SET used = 1 WHERE id = ? AND used = 0").bind(run).run();
  if (used.meta.changes !== 1) return fail(409, "Score already posted");

  const now = Date.now();
  const elapsed = now - row.issued_at;
  if (elapsed > Number(env.MAX_RUN_MS)) return fail(409, "Run too old");
  if (duration > elapsed + Number(env.DURATION_SLACK_MS)) return fail(403, "Score rejected");
  const seconds = duration / 1000;
  if (score > seconds * Number(env.MAX_SCORE_PER_SEC) + Number(env.SCORE_GRACE)) return fail(403, "Score rejected");
  if (wave > Math.floor(seconds / Number(env.MIN_SEC_PER_WAVE)) + 1) return fail(403, "Score rejected");

  const res = await env.DB.prepare(
    `INSERT INTO best (account_id, mode, score, wave, duration_ms, updated_at) VALUES (?, ?, ?, ?, ?, ?)
     ON CONFLICT (account_id, mode) DO UPDATE SET
       score = excluded.score, wave = excluded.wave, duration_ms = excluded.duration_ms, updated_at = excluded.updated_at
     WHERE excluded.score > best.score`
  ).bind(acc.id, mode, score, wave, duration, now).run();
  return json({ ...(await board(env, mode, null, acc)), new_best: res.meta.changes === 1 });
}

// Top `limit` best scores for `mode`, plus the account's own rank when signed in.
async function board(env, mode, limit, acc) {
  mode = modes(env).includes(mode) ? mode : modes(env)[0];
  limit = Math.min(Math.max(parseInt(limit) || 50, 1), MAX_LIMIT);
  const { results } = await env.DB.prepare(
    `SELECT a.name, b.score, b.wave FROM best b JOIN accounts a ON a.id = b.account_id
     WHERE b.mode = ? ORDER BY b.score DESC, b.updated_at ASC LIMIT ?`
  ).bind(mode, limit).all();
  let me = null;
  if (acc) {
    const mine = await env.DB.prepare("SELECT score, updated_at FROM best WHERE account_id = ? AND mode = ?")
      .bind(acc.id, mode).first();
    me = { name: acc.name, rank: 0, score: 0 };
    if (mine) {
      const above = await env.DB.prepare(
        "SELECT COUNT(*) AS n FROM best WHERE mode = ? AND (score > ? OR (score = ? AND updated_at < ?))"
      ).bind(mode, mine.score, mine.score, mine.updated_at).first("n");
      me = { name: acc.name, rank: above + 1, score: mine.score };
    }
  }
  return { mode, entries: results, me };
}

// --- Helpers ----------------------------------------------------------------

const enc = new TextEncoder();

function modes(env) {
  return String(env.MODES).split(",").map((m) => m.trim());
}

function isCount(v) {
  return Number.isInteger(v) && v >= 0 && v <= 1e9;
}

async function readJson(req) {
  try {
    const b = await req.json();
    return b && typeof b === "object" ? b : {};
  } catch {
    return {};
  }
}

function json(data, status = 200) {
  return new Response(JSON.stringify(data), { status, headers: { ...CORS, "Content-Type": "application/json" } });
}

function fail(status, error) {
  return json({ error }, status);
}

function hex(buf) {
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

async function sha256(text) {
  return hex(await crypto.subtle.digest("SHA-256", enc.encode(text)));
}

async function hmac(key, text) {
  const k = await crypto.subtle.importKey("raw", enc.encode(key), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return hex(await crypto.subtle.sign("HMAC", k, enc.encode(text)));
}

async function hashPassword(password, salt) {
  const k = await crypto.subtle.importKey("raw", enc.encode(password), "PBKDF2", false, ["deriveBits"]);
  const bits = await crypto.subtle.deriveBits(
    { name: "PBKDF2", hash: "SHA-256", salt: enc.encode(salt), iterations: PBKDF2_ITERATIONS }, k, 256
  );
  return hex(bits);
}

// Constant-time string compare.
function equal(a, b) {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

// IPs are only kept hashed (keyed, so they can't be brute-forced back).
async function ipKey(req, env) {
  return (await hmac(env.LEADERBOARD_KEY, req.headers.get("CF-Connecting-IP") ?? "local")).slice(0, 32);
}
