// Renders the Game Center achievement images from ios/GameCenter/game-center.json.
//
//   pnpm --filter @silbak/web achievements
//
// Each is the app icon's bare ape (public/favicon.svg, see render-icons.mjs) over
// a --card plate with the achievement's `badge`. Game Center crops the square to a
// circle, so everything that matters stays inside it. Opaque, 1024px.
import { chromium } from "playwright";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..", "..", "..");
const svg = readFileSync(join(root, "apps/web/public/favicon.svg"), "utf8");
const font = readFileSync(join(root, "ios/Silbak/Fonts/ibm-plex-sans-condensed-latin-700-normal.woff2")).toString("base64");
const { achievements } = JSON.parse(readFileSync(join(root, "ios/GameCenter/game-center.json"), "utf8"));

const browser = await chromium.launch(process.env.CHROMIUM_PATH ? { executablePath: process.env.CHROMIUM_PATH } : {});
const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
await page.setContent(`<!doctype html><meta charset="utf-8"><style>
  @font-face{font-family:Plex;font-weight:700;src:url(data:font/woff2;base64,${font})}
  body{margin:0;width:1024px;height:1024px;background:#e3c08a;overflow:hidden;position:relative}
  svg{position:absolute;left:122px;top:30px;width:780px;height:780px}
  #plate{position:absolute;left:0;right:0;top:640px;height:384px;background:#2a7744;border-top:14px solid #1a1614;
    font:700 210px/250px Plex;text-align:center;color:#fbefd3;text-shadow:7px 7px 0 #1a1614}
</style>${svg}<div id="plate"></div>`);
await page.evaluate(async () => {
  const field = document.querySelector("#field");
  field.nextElementSibling.remove();
  field.remove();
  document.querySelector('g[clip-path="url(#disc)"]').removeAttribute("clip-path");
  await document.fonts.load("700 210px Plex");
});
for (const { id, badge } of achievements) {
  await page.evaluate((t) => { document.querySelector("#plate").textContent = t; }, badge);
  await page.screenshot({ path: join(root, "ios/GameCenter/achievements", `${id}.png`) });
}
await browser.close();
console.log(`wrote ${achievements.length} images`);
