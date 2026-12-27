#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="${PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
[[ "$PORT" =~ ^[0-9]+$ ]] && (( PORT > 0 && PORT < 65536 )) || { echo "PORT must be a valid TCP port." >&2; exit 1; }
export PORT

# Worker metadata and deployment evidence live outside the project; built files stay in PROJECT_DIR.
WEB_META_DIR="${OPENCODE_WEB_DIR:-${RUNNER_TEMP:-/home/runner/work/_temp}/omgithub-web}"
DIST_DIR="$PROJECT_DIR/dist"
/usr/bin/time -p mkdir -p "$DIST_DIR" "$WEB_META_DIR"

if [[ -f "$PROJECT_DIR/package.json" ]]; then
  if [[ -f "$PROJECT_DIR/package-lock.json" ]]; then
    /usr/bin/time -p npm ci --no-audit --no-fund
  else
    /usr/bin/time -p npm install --no-audit --no-fund
  fi
  if /usr/bin/time -p node -e 'const p=require(process.argv[1]); process.exit(p.scripts?.build ? 0 : 1)' "$PROJECT_DIR/package.json"; then
    /usr/bin/time -p npm run build
  fi
  if [[ -f "$DIST_DIR/index.html" ]]; then
    STATIC_DIR="$DIST_DIR"
  elif [[ -f "$PROJECT_DIR/build/index.html" ]]; then
    STATIC_DIR="$PROJECT_DIR/build"
  elif [[ -f "$PROJECT_DIR/index.html" ]]; then
    STATIC_DIR="$PROJECT_DIR"
  else
    echo "Build completed without a static index.html in dist/, build/, or the project root." >&2
    exit 1
  fi
elif [[ -f "$PROJECT_DIR/index.html" ]]; then
  STATIC_DIR="$PROJECT_DIR"
else
  # This repository has no app source yet. Generate a self-contained playable Floridsdorf
  # prototype as build output so startup and capture can be verified without external deps.
  /usr/bin/time -p tee "$DIST_DIR/index.html" >/dev/null <<'HTML'
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="theme-color" content="#101a1b"><title>Night Lines — Floridsdorf</title>
<style>
:root{color-scheme:dark;--bg:#101a1b;--panel:#172526;--line:#2e4441;--cream:#f3ead5;--muted:#a9b5a8;--mint:#b8d7a2;--gold:#edc77c;--red:#e78d76}*{box-sizing:border-box}body{margin:0;background:radial-gradient(ellipse at 75% 4%,#284442 0,transparent 35%),var(--bg);color:var(--cream);font:16px/1.5 system-ui,-apple-system,Segoe UI,sans-serif;min-height:100vh}button{font:inherit;color:inherit}.shell{max-width:1120px;margin:auto;padding:28px 30px 50px}.top{display:flex;justify-content:space-between;align-items:center;border-bottom:1px solid var(--line);padding-bottom:16px}.brand{font-size:13px;letter-spacing:.16em;text-transform:uppercase;color:var(--mint);font-weight:750}.date{font-size:13px;color:var(--muted)}.hero{padding:42px 0 28px;display:grid;grid-template-columns:1.35fr .65fr;gap:40px;align-items:end}.eyebrow{font-size:12px;letter-spacing:.18em;text-transform:uppercase;color:var(--gold)}h1{font-family:Georgia,serif;font-weight:500;line-height:1.02;font-size:clamp(42px,7vw,76px);margin:12px 0 18px;letter-spacing:-.04em}.intro{max-width:610px;color:#c1c9bb;margin:0;font-size:17px}.weather{border-left:1px solid var(--line);padding:10px 0 10px 24px;color:var(--muted);font-size:14px}.weather strong{display:block;color:var(--cream);font:24px Georgia,serif;margin:6px 0}.layout{display:grid;grid-template-columns:1fr 320px;gap:20px}.card{background:linear-gradient(145deg,#192a2a,#152222);border:1px solid var(--line);border-radius:16px;padding:22px}.card h2{margin:0;font-size:13px;letter-spacing:.15em;text-transform:uppercase;color:var(--muted)}.stats{display:grid;grid-template-columns:repeat(4,1fr);gap:12px;margin:18px 0 24px}.stat{padding:13px;background:#10201f;border:1px solid #293d39;border-radius:11px}.stat-head{display:flex;justify-content:space-between;gap:8px;font-size:12px;color:var(--muted)}.stat strong{font-size:17px;color:var(--cream)}.bar{height:5px;border-radius:9px;background:#31403b;margin-top:10px;overflow:hidden}.bar i{display:block;height:100%;width:70%;background:var(--mint);transition:width .3s,background .3s}.scene{border-left:2px solid #597c66;padding:2px 0 2px 17px;margin:20px 0 22px}.scene strong{display:block;font:22px Georgia,serif;margin-bottom:4px}.scene span{font-size:14px;color:var(--muted)}.choices{display:grid;grid-template-columns:1fr 1fr;gap:10px}.choice{background:#203331;border:1px solid #39524c;border-radius:10px;padding:14px;text-align:left;cursor:pointer;transition:transform .15s,border .15s,background .15s}.choice:hover,.choice:focus-visible{transform:translateY(-2px);border-color:var(--mint);background:#29413c;outline:none}.choice b{display:block;font-size:14px;color:#e5efdc}.choice small{display:block;color:var(--muted);margin-top:4px;line-height:1.4}.side{display:flex;flex-direction:column;gap:14px}.map{height:143px;border-radius:11px;background:linear-gradient(0deg,#101d1cdd,#101d1c66),repeating-linear-gradient(45deg,transparent 0 24px,#668378 25px 26px,transparent 27px 48px),#24403a;position:relative;overflow:hidden}.map:before,.map:after{content:"";position:absolute;left:-10%;width:125%;height:2px;background:#e4c881;transform:rotate(-17deg);top:56%}.map:after{transform:rotate(35deg);background:#87a9a0;top:31%}.map-label{position:absolute;z-index:1;left:45%;top:46%;font-size:11px;color:white;background:#162220dd;padding:4px 8px;border-radius:5px}.location{font-size:14px;color:#d9e3d3;margin:13px 0 0}.location small{display:block;color:var(--muted);margin-top:3px}.note{font-size:13px;color:var(--muted);margin:0}.log{max-height:160px;overflow:auto;display:flex;flex-direction:column;gap:7px;margin-top:12px}.log p{font-size:13px;margin:0;color:#d2dbc9;padding-left:12px;border-left:1px solid #54725f}.end{position:fixed;inset:0;background:#0a1312eF;display:none;place-items:center;padding:20px}.end.show{display:grid}.endbox{max-width:490px;background:#172626;border:1px solid var(--line);border-radius:18px;padding:32px;text-align:center}.endbox h2{font:36px Georgia,serif;color:var(--cream);margin:8px}.endbox p{color:var(--muted)}.restart{background:var(--mint);color:#18231c;border:0;border-radius:8px;padding:11px 20px;font-weight:700;cursor:pointer}.footer{margin-top:20px;text-align:center;color:#8f9d90;font-size:11px}
@media(max-width:760px){.shell{padding:18px 16px 30px}.hero{grid-template-columns:1fr;gap:14px;padding:28px 0 20px}.weather{border-left:0;border-top:1px solid var(--line);padding:12px 0 0}.layout{grid-template-columns:1fr}.side{display:grid;grid-template-columns:1fr}.stats{grid-template-columns:1fr 1fr;gap:8px}.card{padding:17px}.choices{grid-template-columns:1fr}.top{align-items:flex-start}.date{text-align:right}.hero h1{font-size:48px}}
</style>
</head>
<body><main class="shell">
<header class="top"><div class="brand">Night Lines <span style="color:#7e9285">/ Vienna field notes</span></div><div class="date" id="day">MONDAY · 04:47</div></header>
<section class="hero"><div><div class="eyebrow">A small survival story · Floridsdorf</div><h1>One night<br>at a time.</h1><p class="intro">The first tram is still an hour away. Make a few choices, look after your energy, and find a little room to breathe. This is a fictional, compassionate prototype — not advice or a directory of real services.</p></div><div class="weather">NORTH WIND · 3°C<strong>Before sunrise</strong>Light rain over the station. The streets are quiet, for now.</div></section>
<section class="layout"><article class="card"><h2>Your evening</h2><div class="stats" id="stats"></div><div class="scene"><strong id="scene-title">Outside Floridsdorf station</strong><span id="scene-copy">A warm drink, a safe place to rest, or someone to talk to: which feels most important right now?</span></div><div class="choices" id="choices"></div></article>
<aside class="side"><section class="card"><h2>Tonight's map</h2><div class="map"><span class="map-label">Floridsdorf</span></div><p class="location">Wien Floridsdorf <small>U6 · S-Bahn · tram interchange</small></p><p class="note" style="margin-top:10px">Public space, changing weather, and familiar routes. Every night can unfold differently.</p></section><section class="card"><h2>Field notes</h2><div class="log" id="log" aria-live="polite"></div></section></aside></section>
<p class="footer">A fictional scenario about getting through a hard night with dignity. If you need help in real life, contact local emergency or social services.</p></main>
<div class="end" id="end"><div class="endbox"><div class="eyebrow">A new morning</div><h2 id="end-title">You made it through.</h2><p id="end-copy"></p><button class="restart" id="restart">Begin another night</button></div></div>
<script>
(()=>{const initial={warmth:58,food:55,energy:64,hope:62,day:1};let s={...initial};const names={warmth:'Warmth',food:'Food',energy:'Energy',hope:'Hope'};const actions=[{title:'Find a warm drink',text:'Take a short break in a welcoming public place.',cost:{energy:8,hope:1},gain:{warmth:20,food:5},log:'You found a moment indoors and warmed your hands.'},{title:'Ask about support',text:'Speak with a local outreach worker when one is available.',cost:{energy:9},gain:{hope:21,warmth:5},log:'A patient conversation made the next step feel possible.'},{title:'Rest somewhere sheltered',text:'Pause under cover and save some energy.',cost:{food:8},gain:{energy:20,warmth:8},log:'You rested out of the rain and let your shoulders drop.'},{title:'Share a meal',text:'Accept a simple meal and take time to eat.',cost:{energy:6,hope:1},gain:{food:25,hope:7},log:'A meal and a kind word helped settle the evening.'},{title:'Walk a familiar route',text:'Move gently and check in on how you feel.',cost:{food:8,energy:10},gain:{warmth:8,hope:12},log:'The familiar streets brought back a little steadiness.'},{title:'Call someone you trust',text:'Use a quiet moment to reconnect.',cost:{energy:5},gain:{hope:22,energy:4},log:'You heard a familiar voice. You are not carrying everything alone.'}];const $=id=>document.getElementById(id);function render(){ $('day').textContent=['MONDAY','TUESDAY','WEDNESDAY','THURSDAY','FRIDAY','SATURDAY','SUNDAY'][(s.day-1)%7]+' · '+(s.day===1?'04:47':'05:12');$('stats').innerHTML=Object.entries(names).map(([k,n])=>`<div class="stat"><div class="stat-head"><span>${n}</span><strong>${s[k]}</strong></div><div class="bar"><i style="width:${s[k]}%;background:${s[k]<30?'var(--red)':s[k]<55?'var(--gold)':'var(--mint)'}"></i></div></div>`).join('');$('choices').innerHTML=actions.map((a,i)=>`<button class="choice" data-i="${i}"><b>${a.title}</b><small>${a.text}</small></button>`).join('');document.querySelectorAll('.choice').forEach(b=>b.onclick=()=>act(+b.dataset.i));$('scene-title').textContent=s.day===1?'Outside Floridsdorf station':'The first light, near Floridsdorf';$('scene-copy').textContent=s.day===1?'A warm drink, a safe place to rest, or someone to talk to: which feels most important right now?':'The night has passed. Take a breath, look after yourself, and choose one gentle next step.'}function act(i){const a=actions[i];for(const k in a.cost)s[k]=Math.max(0,s[k]-a.cost[k]);for(const k in a.gain)s[k]=Math.min(100,s[k]+a.gain[k]);const p=document.createElement('p');p.textContent=a.log;$('log').prepend(p);if([...Object.keys(names)].some(k=>s[k]<=0)){finish(false);return}if(document.querySelectorAll('#log p').length%3===0){s.day++;s.warmth=Math.max(0,s.warmth-8);s.food=Math.max(0,s.food-9);s.energy=Math.max(0,s.energy-7);s.hope=Math.max(0,s.hope-3);if(s.day>3){finish(true);return}}render()}function finish(ok){$('end-title').textContent=ok?'You made it through.':'A difficult night';$('end-copy').textContent=ok?'Three nights, one step at a time. There is no single right way through — every small act of care counted.':'Some nights ask more than one person can carry. In real life, reaching out for support is a strong next step.';$('end').classList.add('show')}$('restart').onclick=()=>{s={...initial};$('log').innerHTML='';$('end').classList.remove('show');render()};render()})();
</script></body></html>
HTML
  STATIC_DIR="$DIST_DIR"
fi

STATIC_DIR="$(cd "$STATIC_DIR" && pwd)"
case "$STATIC_DIR/" in "$PROJECT_DIR/"*) ;; *) echo "Static directory must stay inside PROJECT_DIR." >&2; exit 1 ;; esac
[[ -f "$STATIC_DIR/index.html" ]] || { echo "Missing $STATIC_DIR/index.html" >&2; exit 1; }
export STATIC_DIR PROJECT_DIR WEB_META_DIR
/usr/bin/time -p node <<'NODE'
const fs = require('node:fs');
const path = require('node:path');
const http = require('node:http');
const root = path.resolve(process.env.STATIC_DIR);
const project = path.resolve(process.env.PROJECT_DIR);
const metadata = path.resolve(process.env.WEB_META_DIR);
fs.mkdirSync(metadata, { recursive: true });
fs.writeFileSync(path.join(metadata, 'deployment-output.json'), JSON.stringify({ project, directory: root }));
const types = { '.html':'text/html; charset=utf-8', '.css':'text/css; charset=utf-8', '.js':'application/javascript; charset=utf-8', '.json':'application/json', '.svg':'image/svg+xml', '.png':'image/png', '.jpg':'image/jpeg', '.webp':'image/webp', '.ico':'image/x-icon' };
const server = http.createServer((req, res) => {
  let pathname;
  try { pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname); } catch { res.writeHead(400).end('Bad request'); return; }
  let file = path.resolve(root, '.' + pathname);
  if (file !== root && !file.startsWith(root + path.sep)) { res.writeHead(403).end('Forbidden'); return; }
  try {
    if (fs.statSync(file).isDirectory()) file = path.join(file, 'index.html');
    const body = fs.readFileSync(file);
    res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-cache', 'Content-Length': body.length });
    res.end(body);
  } catch { res.writeHead(404, { 'Content-Type':'text/plain; charset=utf-8' }).end('Not found'); }
});
server.listen(Number(process.env.PORT || 3000), '0.0.0.0', () => console.log(`Serving ${root} on port ${process.env.PORT || 3000}`));
NODE
