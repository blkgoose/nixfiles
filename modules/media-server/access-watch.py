import glob
import html
import ipaddress
import json
import os
import re
import subprocess
import sys
import threading
import time
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

STATE_DIR = os.environ["STATE_DIR"]
STATE_FILE = f"{STATE_DIR}/state.json"
EVENTS_FILE = f"{STATE_DIR}/events.jsonl"
CURSOR_FILE = f"{STATE_DIR}/journal.cursor"
JOURNALCTL = os.environ["JOURNALCTL"]
JELLYFIN_URL = os.environ["JELLYFIN_URL"]
JELLYFIN_API_KEY = os.environ["JELLYFIN_API_KEY"]
LOG_GLOB = os.environ["LOG_GLOB"]
SKIP_SITES = set(os.environ["SKIP_SITES"].split(","))
PORT = int(os.environ["PORT"])
INTERVAL = int(os.environ.get("INTERVAL", "60"))
MAX_ROWS = 500
PUBLIC_URIS = ("/api/v1/settings/public", "/api/v1/status")

lock = threading.Lock()
BAN_RE = re.compile(r"\[([\w-]+)\] (?:Restore )?Ban (\S+)")
KINDS = {"new_ip": "IP nuovo", "ban": "Ban"}


def log(msg):
    print(msg, file=sys.stderr, flush=True)


def record(kind, source, ip, user="", detail="", ts=None):
    event = {"ts": ts or time.time(), "kind": kind, "source": source, "user": user, "ip": ip, "detail": detail}
    with lock, open(EVENTS_FILE, "a") as f:
        f.write(json.dumps(event) + "\n")


def load_events():
    events = []
    try:
        with open(EVENTS_FILE) as f:
            for line in f:
                try:
                    events.append(json.loads(line))
                except ValueError:
                    continue
    except FileNotFoundError:
        pass
    return events


def load_state():
    try:
        with open(STATE_FILE) as f:
            return json.load(f)
    except FileNotFoundError:
        return {"jellyfin": {}, "seen": {}, "offsets": {}}


def save_state(state):
    tmp = STATE_FILE + ".tmp"
    with open(tmp, "w") as f:
        json.dump(state, f, indent=1, sort_keys=True)
    os.replace(tmp, STATE_FILE)


def public_ip(raw):
    raw = raw.strip()
    if raw.count(":") == 1:
        raw = raw.split(":")[0]
    try:
        ip = ipaddress.ip_address(raw)
    except ValueError:
        return None
    if isinstance(ip, ipaddress.IPv6Address) and ip.ipv4_mapped:
        ip = ip.ipv4_mapped
    if not ip.is_global:
        return None
    return str(ip)


def now_iso():
    return time.strftime("%Y-%m-%dT%H:%M:%S")


def check_jellyfin(state):
    req = urllib.request.Request(
        f"{JELLYFIN_URL}/Sessions",
        headers={"Authorization": f'MediaBrowser Token="{JELLYFIN_API_KEY}"'},
    )
    with urllib.request.urlopen(req, timeout=15) as r:
        sessions = json.load(r)
    seen = state["jellyfin"]
    for s in sessions:
        user = s.get("UserName")
        ip = public_ip(s.get("RemoteEndPoint") or "")
        key = f"{user}|{ip}"
        if not user or not ip or key in seen:
            continue
        record("new_ip", "Jellyfin", ip, user, f"{s.get('Client')} su {s.get('DeviceName')}")
        seen[key] = now_iso()
        save_state(state)


def check_sites(state):
    seen = state["seen"]
    offsets = state["offsets"]
    for path in glob.glob(LOG_GLOB):
        site = os.path.basename(path).removeprefix("access-").split(".")[0]
        if site in SKIP_SITES:
            continue
        seed = path not in offsets
        st = os.stat(path)
        pos = offsets.get(path, [None, 0])
        if pos[0] != st.st_ino or pos[1] > st.st_size:
            pos = [st.st_ino, 0]
        with open(path, "rb") as f:
            f.seek(pos[1])
            for raw in f:
                if not raw.endswith(b"\n"):
                    break
                pos[1] += len(raw)
                try:
                    d = json.loads(raw)
                    req = d["request"]
                except (ValueError, KeyError):
                    continue
                uri = req.get("uri", "")
                if d.get("status") not in (200, 304) or not uri.startswith("/api/") or uri.startswith(PUBLIC_URIS):
                    continue
                ip = public_ip(req.get("client_ip", ""))
                key = f"{site}|{ip}"
                if not ip or key in seen:
                    continue
                seen[key] = now_iso()
                if not seed:
                    ua = (req.get("headers", {}).get("User-Agent") or ["?"])[0][:100]
                    record("new_ip", site.capitalize(), ip, "", ua, ts=d.get("ts"))
        offsets[path] = pos
        save_state(state)


def poll_loop():
    state = load_state()
    while True:
        for name, fn in (("jellyfin", check_jellyfin), ("sites", check_sites)):
            try:
                fn(state)
            except Exception as e:
                log(f"{name} check failed: {e!r}")
        time.sleep(INTERVAL)


def ban_loop():
    # Without a saved cursor journalctl starts from the oldest entry, which backfills past bans once.
    cmd = [JOURNALCTL, "-u", "fail2ban.service", "-f", "-o", "json", "--cursor-file", CURSOR_FILE]
    while True:
        try:
            with subprocess.Popen(cmd, stdout=subprocess.PIPE, text=True) as p:
                for line in p.stdout:
                    try:
                        entry = json.loads(line)
                    except ValueError:
                        continue
                    m = BAN_RE.search(str(entry.get("MESSAGE", "")))
                    if m:
                        ts = int(entry["__REALTIME_TIMESTAMP"]) / 1e6
                        record("ban", m.group(1), m.group(2), "", "", ts=ts)
        except Exception as e:
            log(f"ban reader failed: {e!r}")
        time.sleep(10)


PAGE_CSS = """
:root { --bg:#0f1115; --card:#181b22; --border:#2a2e37; --text:#e8e9ec; --muted:#9aa0ab; --accent:#e0383a; --ok:#3fb27f; }
* { box-sizing: border-box; }
body { margin:0; padding:24px; background:var(--bg); color:var(--text);
  font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif; }
h1 { font-size:1.6rem; margin:0 0 20px; }
.stats { display:flex; gap:12px; flex-wrap:wrap; margin-bottom:20px; }
.stat { background:var(--card); border:1px solid var(--border); border-radius:12px; padding:12px 18px; }
.stat b { display:block; font-size:1.6rem; }
.stat span { color:var(--muted); font-size:.8rem; }
.controls { display:flex; gap:10px; flex-wrap:wrap; margin-bottom:16px; }
input, select { background:var(--card); border:1px solid var(--border); color:var(--text);
  padding:8px 12px; border-radius:8px; font-size:.95rem; }
input { min-width:240px; }
table { width:100%; border-collapse:collapse; background:var(--card); border:1px solid var(--border);
  border-radius:12px; overflow:hidden; font-size:.88rem; }
th, td { text-align:left; padding:8px 12px; border-bottom:1px solid var(--border); }
th { color:var(--muted); font-weight:600; font-size:.78rem; }
td.mono { font-family:ui-monospace,Menlo,Consolas,monospace; }
td.muted { color:var(--muted); }
.badge { display:inline-block; padding:2px 8px; border-radius:6px; font-size:.75rem; font-weight:600; }
.badge.new_ip { background:#1d3a2e; color:var(--ok); }
.badge.ban { background:#3d1c1d; color:var(--accent); }
.hidden { display:none; }
"""

PAGE_JS = """
const q = document.getElementById('q'), k = document.getElementById('kind');
const rows = Array.from(document.querySelectorAll('tbody tr'));
function apply() {
  const t = q.value.trim().toLowerCase();
  rows.forEach(r => r.classList.toggle('hidden',
    !(r.textContent.toLowerCase().includes(t) && (!k.value || r.dataset.kind === k.value))));
}
q.addEventListener('input', apply); k.addEventListener('change', apply);
setInterval(() => { if (!q.value && !k.value) location.reload(); }, 30000);
"""


def render():
    events = load_events()
    day_ago = time.time() - 86400
    new_24 = sum(1 for e in events if e["kind"] == "new_ip" and e["ts"] >= day_ago)
    ban_24 = sum(1 for e in events if e["kind"] == "ban" and e["ts"] >= day_ago)
    users = len({e["user"] for e in events if e["kind"] == "new_ip" and e["user"]})
    rows = []
    for e in sorted(events, key=lambda e: e["ts"], reverse=True)[:MAX_ROWS]:
        when = time.strftime("%d/%m %H:%M", time.localtime(e["ts"]))
        kind = e["kind"]
        rows.append(
            f'<tr data-kind="{html.escape(kind)}"><td class="muted">{when}</td>'
            f'<td><span class="badge {html.escape(kind)}">{html.escape(KINDS.get(kind, kind))}</span></td>'
            f'<td>{html.escape(e["source"])}</td><td>{html.escape(e["user"]) or "-"}</td>'
            f'<td class="mono">{html.escape(e["ip"])}</td><td class="muted">{html.escape(e["detail"])}</td></tr>'
        )
    return f"""<!DOCTYPE html>
<html lang="it"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Accessi NAS</title><style>{PAGE_CSS}</style></head><body>
<h1>Accessi NAS</h1>
<div class="stats">
  <div class="stat"><b>{new_24}</b><span>IP nuovi, ultime 24h</span></div>
  <div class="stat"><b>{ban_24}</b><span>ban, ultime 24h</span></div>
  <div class="stat"><b>{users}</b><span>utenti Jellyfin visti da fuori</span></div>
</div>
<div class="controls">
  <input type="search" id="q" placeholder="Cerca utente, IP, servizio...">
  <select id="kind"><option value="">Tutti gli eventi</option><option value="new_ip">IP nuovi</option><option value="ban">Ban</option></select>
</div>
<table><thead><tr><th>Quando</th><th>Tipo</th><th>Servizio</th><th>Utente</th><th>IP</th><th>Dettaglio</th></tr></thead>
<tbody>{"".join(rows) or '<tr><td colspan="6" class="muted">Nessun evento.</td></tr>'}</tbody></table>
<script>{PAGE_JS}</script></body></html>"""


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path.split("?")[0] != "/":
            self.send_error(404)
            return
        body = render().encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


def main():
    threading.Thread(target=poll_loop, daemon=True).start()
    threading.Thread(target=ban_loop, daemon=True).start()
    ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()


main()
