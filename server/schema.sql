-- Leaderboard tables (Cloudflare D1 / SQLite). Safe to re-run.

-- Name + password accounts, so a player keeps their score across browsers.
CREATE TABLE IF NOT EXISTS accounts (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE COLLATE NOCASE,
  salt TEXT NOT NULL,
  hash TEXT NOT NULL,             -- PBKDF2-SHA256 of the password
  created_at INTEGER NOT NULL
);

-- Sign-in tokens (only their SHA-256 is stored).
CREATE TABLE IF NOT EXISTS sessions (
  token_hash TEXT PRIMARY KEY,
  account_id INTEGER NOT NULL,
  created_at INTEGER NOT NULL
);

-- One row per started run: the server's own clock bounds how long it was played.
CREATE TABLE IF NOT EXISTS runs (
  id TEXT PRIMARY KEY,
  ip TEXT NOT NULL,
  issued_at INTEGER NOT NULL,
  used INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS runs_ip ON runs(ip, issued_at);

-- Best score per account and mode.
CREATE TABLE IF NOT EXISTS best (
  account_id INTEGER NOT NULL,
  mode TEXT NOT NULL,
  score INTEGER NOT NULL,
  wave INTEGER NOT NULL,
  duration_ms INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (account_id, mode)
);
CREATE INDEX IF NOT EXISTS best_mode_score ON best(mode, score DESC, updated_at);

-- Sign-in attempts per IP, for rate limiting password guesses.
CREATE TABLE IF NOT EXISTS login_attempts (
  ip TEXT NOT NULL,
  at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS login_attempts_ip ON login_attempts(ip, at);
