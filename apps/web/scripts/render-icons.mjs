// Rasterises public/favicon.svg into the PNG fallbacks index.html links.
//
//   pnpm --filter @silbak/web icons
//
// favicon.svg is the source of truth and the only file to edit; these outputs exist
// because an SVG favicon is not universally honoured (Safari < 16.4) and because iOS
// home-screen icons must be PNG. Committed rather than built, so a static deploy needs
// no image toolchain — re-run this after touching the SVG.
//
// Chromium is the rasteriser because it is the renderer the icon actually has to
// survive, and because Playwright is already a dev dependency. CHROMIUM_PATH overrides
// the browser binary for environments that ship their own (CI images, sandboxes).
import { chromium } from "playwright";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const publicDir = join(dirname(fileURLToPath(import.meta.url)), "..", "public");
const iosIconDir = join(publicDir, "..", "..", "..", "ios", "Silbak", "Assets.xcassets", "AppIcon.appiconset");
const svg = readFileSync(join(publicDir, "favicon.svg"), "utf8");

const targets = [
  // The tab-bar fallback. Keeps the mark's rounded corners, so the transparent
  // corner pixels have to survive: screenshot with omitBackground.
  { file: "favicon-32.png", size: 32, squared: false },
  // iOS masks home-screen icons itself and composites anything transparent onto
  // black, so this one is full-bleed with square corners.
  { file: "apple-touch-icon.png", size: 180, squared: true },
  // The native iPhone app's icon (ios/, plan phase 4): one 1024px image, from
  // which Xcode derives every size. It must be opaque — App Store Connect
  // rejects an icon with an alpha channel — so no omitBackground. Bare: the
  // ape alone on --rock, no --card panel. At home-screen size the green ring
  // read as a border inside iOS's own mask, so the disc colour fills the
  // whole square and the disc clip comes off (on a flat field it would cut
  // the ape along an edge nobody can see).
  { file: "AppIcon-1024.png", dir: iosIconDir, size: 1024, squared: true, opaque: true, bare: true },
];

const browser = await chromium.launch(
  process.env.CHROMIUM_PATH ? { executablePath: process.env.CHROMIUM_PATH } : {},
);
const page = await browser.newPage();

for (const { file, dir = publicDir, size, squared, opaque = false, bare = false } of targets) {
  await page.setViewportSize({ width: size, height: size });
  await page.setContent(
    `<!doctype html><meta charset="utf-8">
     <style>html,body{margin:0;padding:0;background:transparent}
            svg{display:block;width:${size}px;height:${size}px}</style>
     ${svg}`,
  );
  if (squared) {
    await page.evaluate(() => document.querySelector("#field")?.setAttribute("rx", "0"));
  }
  if (bare) {
    await page.evaluate(() => {
      const field = document.querySelector("#field");
      const disc = field?.nextElementSibling; // the --rock portrait disc
      field?.setAttribute("fill", disc?.getAttribute("fill") ?? "#e3c08a");
      document.querySelector('g[clip-path="url(#disc)"]')?.removeAttribute("clip-path");
    });
  }
  const path = join(dir, file);
  await page.locator("svg").screenshot({ path, omitBackground: !opaque });
  console.log(`wrote ${path} (${size}x${size})`);
}

await browser.close();
