// Renders the 1.6 stickers from scripts/stickers-1.6.html to MessagesExtension/Stickers/<name>.png (408 px, see-through).
// Run from the repo root: node scripts/render-stickers-1.6.js (needs Playwright with Chromium).
const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const page = path.resolve('scripts/stickers-1.6.html');
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 200, height: 200 }, deviceScaleFactor: 2.04 });
  await p.goto('file://' + page + '?s=sixSeven');
  const names = await p.evaluate(() => window.NAMES);
  for (const n of names) {
    await p.goto('file://' + page + '?s=' + n);
    await p.evaluate(() => document.fonts.ready);
    await p.screenshot({ path: `MessagesExtension/Stickers/${n}.png`, omitBackground: true, clip: { x: 0, y: 0, width: 200, height: 200 } });
  }
  await b.close();
  console.log(`rendered ${names.length} stickers`);
})();
