// Lädt das Spiel wie auf dem Handy, misst Ladezeit und Speicher, macht Bilder von Vorspann und Lobby
const p = require(process.argv[2] + '/node_modules/puppeteer-core'), O = process.argv[3], w = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  const b = await p.launch({ executablePath: '/usr/bin/google-chrome', headless: 'new', protocolTimeout: 120000, args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
  const s = await b.newPage(); await s.setUserAgent('Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) CriOS/140.0.0.0 Mobile/15E148 Safari/604.1');
  await s.setViewport({ width: 844, height: 390, hasTouch: true, isMobile: true, isLandscape: true });
  s.on('console', m => console.log(((Date.now() - t) / 1000).toFixed(1), m.text())); s.on('pageerror', e => console.log('SEITENFEHLER', e.message));
  await s.evaluateOnNewDocument(() => { const m = r => { const x = r.instance || r; for (const v of Object.values(x.exports)) if (v instanceof WebAssembly.Memory) window.__mem = v; return r; }; for (const k of ['instantiate', 'instantiateStreaming']) { const f = WebAssembly[k]; WebAssembly[k] = (...a) => f.apply(WebAssembly, a).then(m); } });
  let t = Date.now(); await s.goto('http://localhost:8099/index.html?touch=1');
  for (let i = 0; i < 22; i++) { await w(12000); const g = await s.evaluate(() => window.__mem ? window.__mem.buffer.byteLength / 1048576 : 0).catch(() => -1); console.log('SPEICHER', i, g, 'MB'); if (i % 2) await s.screenshot({ path: O + '/schau_' + i + '.png' }).catch(e => console.log(e.message)); }
  await b.close();
})();
