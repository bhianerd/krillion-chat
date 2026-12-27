// Renders the card pictures (Tools/card_scenes.py) to PNG, and preview sheets of whole cards.
// node Tools/render_cards.js <svg dir> <out dir> [sheets]   Needs Playwright; sheets also need Nunito woff2 files in $NUNITO.
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const [svgs, out, sheets] = process.argv.slice(2);
const cards = JSON.parse(fs.readFileSync('Tools/cards.json')), A = 'MessagesExtension/Assets.xcassets/';
const uri = (f, t) => `data:${t};base64,${fs.readFileSync(f).toString('base64')}`;
const font = w => `@font-face{font-family:Nunito;font-weight:${w};src:url(${uri(path.join(process.env.NUNITO, `nunito-latin-${w}-normal.woff2`), 'font/woff2')})}`;
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch();
  if (!sheets) {
    const p = await b.newPage({ viewport: { width: 338, height: 210 }, deviceScaleFactor: 2 });
    for (const c of cards) {
      await p.setContent(`<body style="margin:0"><img style="width:338px;height:210px;object-fit:cover;display:block" src="${uri(`${svgs}/scene-${c.number}.svg`, 'image/svg+xml')}">`);
      await p.waitForFunction(() => document.images[0].complete);
      await p.screenshot({ path: `${out}/scene${c.number - 1}.png` });
    }
  } else {
    const css = [700, 800, 900].map(font).join('') + `body{margin:0;background:#efe7fb;padding:18px;font-family:Nunito;color:#4f3861}
      .g{display:grid;grid-template-columns:repeat(var(--n),380px);gap:14px}.c{position:relative;width:380px;height:528px}.c>*{position:absolute}
      .s{left:21px;top:76px;width:338px;height:210px;object-fit:cover;border-radius:19px;outline:2.2px solid #725f81;outline-offset:-2px}.f{inset:0;width:380px;height:528px}
      .t{left:46px;width:288px;top:28px;height:46px;font-weight:900;font-size:25px}.o{left:30px;width:320px;top:333px;height:38px;font-weight:800;font-size:18px;color:#7d6590}
      .d{left:42px;width:296px;top:379px;height:74px;font-weight:900;font-size:18px;line-height:1.2}.n{right:30px;top:294px;height:26px;font-weight:800;font-size:15px;color:#8c7a94}
      .b{left:95px;width:190px;top:467px;height:24px;font-weight:800;font-size:12px}.t,.o,.d,.n,.b{display:grid;place-items:center;text-align:center;text-wrap:balance}`;
    const card = c => { const t = ['common', 'rare', 'legendary'].indexOf(c.rarity), f = `CardFrame${t}${c.remote ? 'Remote' : 'Inperson'}`;
      return `<div class="c"><img class="f" src="${uri(`${A}${f}.imageset/${f.toLowerCase()}.png`, 'image/png')}"><img class="s" src="${uri(`${svgs}/scene-${c.number}.svg`, 'image/svg+xml')}"><div class="t">${esc(c.title)}</div><div class="n">#${String(c.number).padStart(3, '0')}</div><div class="o">${c.kind === 'owe' ? 'Sam owes you' : 'Reply to a card'}</div><div class="d">${esc(c.task)}</div><div class="b">Daily Doodle Club</div></div>`; };
    const p = await b.newPage({ viewport: { width: 1600, height: 900 } });
    const shoot = async (name, list, n) => { await p.setViewportSize({ width: n * 394 + 22, height: 900 }); await p.setContent(`<style>${css}</style><div class="g" style="--n:${n}">${list.map(card).join('')}</div>`); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(300);
      const bad = await p.evaluate(() => [...document.querySelectorAll('.d,.t')].filter(e => e.scrollHeight > e.clientHeight + 1 || e.scrollWidth > e.clientWidth + 1).map(e => e.textContent)); if (bad.length) console.log('Too long:', bad); await p.screenshot({ path: `${out}/${name}.png`, fullPage: true }); };
    await shoot('best-of', [24, 43, 14, 12, 74, 53, 99, 149].map(n => cards[n - 1]), 4);
    for (let i = 0; i < 5; i++) await shoot(`cards-${String(i * 30 + 1).padStart(3, '0')}-${String(i * 30 + 30).padStart(3, '0')}`, cards.slice(i * 30, i * 30 + 30), 6);
  }
  await b.close();
})();
