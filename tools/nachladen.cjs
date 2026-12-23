// Prüft im echten Browser, dass alle Skin- und Gleiterpakete in der Lobby nachgeladen werden und danach wirklich benutzbar sind.
// Aufruf: node tools/nachladen.cjs <ordner mit node_modules> <ausgabeordner> [adresse] [höchstens Sekunden]
// Protokoll je Paket: "NACHLADEN s05 ok" oder "FEHLT s05". Rückgabewert 1, wenn etwas fehlt.
const p = require(process.argv[2] + '/node_modules/puppeteer-core'), O = process.argv[3], A = process.argv[4] || 'http://localhost:8099/index.html', bis = +(process.argv[5] || 420) * 1000;
const soll = [...Array(24)].map((_, i) => 's' + String(i + 1).padStart(2, '0')).concat([...Array(20)].map((_, i) => 'g' + String(i + 1).padStart(2, '0')));
(async () => {
  const b = await p.launch({ executablePath: process.env.CHROME || '/usr/bin/google-chrome', headless: 'new', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
  const s = await b.newPage(); await s.setViewport({ width: 480, height: 230, hasTouch: true, isMobile: true, isLandscape: true });
  const da = new Set(), fehler = []; let geladen = 0, t0 = Date.now();
  s.on('console', m => { const t = m.text(); const k = /^NACHLADEN (\w+) (ok|unlesbar|Fehler.*)/.exec(t); if (k) { if (k[2] === 'ok') da.add(k[1]); else fehler.push(t); console.log(t, '  nach', Math.round((Date.now() - t0) / 1000), 's'); } else if (/ERROR|SCRIPT|fertig|LADEN/i.test(t)) console.log(t.slice(0, 300)); });
  s.on('pageerror', e => { fehler.push('SEITENFEHLER ' + e.message); console.log('SEITENFEHLER', e.message); });
  s.on('response', r => { if (r.url().includes('/paket/')) { geladen++; if (!r.ok()) console.log('HTTP', r.status(), r.url()); } });
  await s.goto(A + (A.includes('?') ? '&' : '?') + 'qual=0&touch=1&test=laden'); while (da.size < soll.length && Date.now() - t0 < bis) await new Promise(r => setTimeout(r, 1000));
  await new Promise(r => setTimeout(r, 15000)); // danach zeigt die Lobby den zuletzt geladenen Skin
  await s.screenshot({ path: O + '/nachladen.png' }).catch(e => console.log(e.message));
  const weg = soll.filter(x => !da.has(x)); for (const x of weg) console.log('FEHLT', x);
  console.log(`NACHLADEN PRÜFUNG ${weg.length ? 'FEHLGESCHLAGEN' : 'ok'}: ${da.size} von ${soll.length} Paketen, ${geladen} Anfragen, ${fehler.length} Fehler, ${Math.round((Date.now() - t0) / 1000)} s`);
  await b.close(); process.exit(weg.length ? 1 : 0);
})().catch(e => { console.log('FEHLT alles:', e.message); process.exit(1); });
