# Leaderboard server

Live: https://flappy-leaderboard.tonasthesecond.workers.dev (Cloudflare account of tonasthesecond).

Cloudflare Worker + D1 (SQLite). Free tier is plenty. Code: `src/index.js`, tables: `schema.sql`.
Name + password accounts, best score per account, signed scores with server-timed runs.

The signing key lives in two places that must match:
- `../secrets.gd` (gitignored; the game loads it; without it the leaderboard is off)
- the Worker: `.dev.vars` locally (gitignored), a Wrangler secret when deployed

## Run locally

```bash
cd server
npm install
npm run db:local       # create tables
npm run dev            # http://localhost:8787
```

Point the game at it by setting `LEADERBOARD_URL = "http://localhost:8787"` in `config.gd`
(don't ship that: a web build on itch.io can't reach your localhost).

## Deploy (once)

```bash
cd server
npx wrangler login                          # opens the browser, sign in to Cloudflare
npx wrangler d1 create flappy-leaderboard   # copy the printed database_id into wrangler.toml
npm run db:remote                           # create tables in the real DB
sed 's/LEADERBOARD_KEY=//' .dev.vars | npx wrangler secret put LEADERBOARD_KEY
npm run deploy                              # prints https://flappy-leaderboard.<you>.workers.dev
# (a new account first needs a workers.dev subdomain: dashboard > Workers, or wrangler asks interactively)
```

Then set `LEADERBOARD_URL` in `config.gd` to that URL (no trailing slash) and re-export the web build.

## Anti-cheat

Deterrence only: the key ships inside the game, so a determined player can pull it out.
- every score is HMAC-signed with the key
- `POST /run` at run start; the server's clock bounds the play time, each run posts once
- score must be <= seconds played x `MAX_SCORE_PER_SEC` (+ `SCORE_GRACE`), wave <= seconds / `MIN_SEC_PER_WAVE` + 1
- sign-ins and runs are rate limited per IP (IPs stored only as keyed hashes)

Tune the limits in `wrangler.toml` `[vars]` and redeploy. If real runs get "Score rejected",
`MAX_SCORE_PER_SEC` is too low.

## Admin

```bash
npx wrangler d1 execute flappy-leaderboard --remote --command "SELECT a.name, b.score FROM best b JOIN accounts a ON a.id = b.account_id ORDER BY score DESC LIMIT 20"
npx wrangler d1 execute flappy-leaderboard --remote --command "DELETE FROM best WHERE account_id = (SELECT id FROM accounts WHERE name = 'cheater')"
```
