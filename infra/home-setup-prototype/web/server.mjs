// PROTOTYPE - shows who Tailscale says is visiting, and that data survives.
import http from 'node:http';
import pg from 'pg';

const pool = new pg.Pool();
pool.on('error', (e) => console.error('database connection lost:', e.message));
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

async function recordStart() {
  for (;;) {
    try {
      await pool.query('create table if not exists app_starts (at timestamptz not null default now())');
      await pool.query('insert into app_starts default values');
      return;
    } catch (e) {
      console.error('waiting for database:', e.message);
      await new Promise((r) => setTimeout(r, 2000));
    }
  }
}

const page = (login, starts, first) => `<!doctype html><html lang="en">
<meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Home setup test</title>
<body style="font:18px system-ui;max-width:32rem;margin:2rem auto;padding:0 1rem">
<h1>Home setup test</h1><p>Made-up data only.</p>
<p>Tailscale says you are: <b>${login ? esc(login) : 'nobody (no identity header)'}</b></p>
<p>The app has started <b>${starts}</b> times since ${esc(first.toISOString())}.</p>
<button style="font:inherit;padding:.6rem 1rem">Try to pretend to be someone else</button>
<p id="r" role="status"></p>
<script>
document.querySelector('button').onclick = async () => {
  const r = document.querySelector('#r');
  try {
    const res = await fetch('/whoami', { headers: { 'Tailscale-User-Login': 'forged@example.invalid' } });
    const { login } = await res.json();
    if (!login) r.textContent = 'UNCLEAR: the app saw no identity at all.';
    else if (login.includes('forged@example.invalid')) r.textContent = 'FAIL: the app believed the forged name.';
    else r.textContent = 'PASS: the forged name was ignored. Still ' + login;
  } catch (e) { r.textContent = 'ERROR: ' + e.message; }
};
</script></body></html>`;

http.createServer(async (req, res) => {
  const login = req.headers['tailscale-user-login'] ?? null;
  const send = (code, type, body) => {
    res.writeHead(code, { 'content-type': type, 'cache-control': 'no-store' });
    res.end(body);
  };
  try {
    if (req.url === '/whoami') return send(200, 'application/json', JSON.stringify({ login }));
    const { rows: [s] } = await pool.query('select count(*)::int n, min(at) first from app_starts');
    if (req.url === '/health') return send(200, 'application/json', JSON.stringify({ starts: s.n }));
    if (req.url === '/') return send(200, 'text/html', page(login, s.n, s.first ?? new Date()));
    send(404, 'text/plain', 'not found');
  } catch (e) {
    console.error(e.message);
    send(503, 'text/plain', 'database not available');
  }
}).listen(3000);
recordStart();
