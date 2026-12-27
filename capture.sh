#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
: "${CAPTURE_URL:?Set CAPTURE_URL to the exact preview URL}" "${CAPTURE_DIR:?Set CAPTURE_DIR for screenshot evidence}"
/usr/bin/time -p mkdir -p "$CAPTURE_DIR"
/usr/bin/time -p node --input-type=module <<'NODE'
import { createRequire } from 'node:module';
import { mkdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { performance } from 'node:perf_hooks';

const started = performance.now();
const timed = async (label, fn) => {
  const t = performance.now();
  try { return await fn(); }
  finally { console.log(`timing ${label}: ${((performance.now() - t) / 1000).toFixed(2)}s`); }
};
const url = process.env.CAPTURE_URL;
const output = process.env.CAPTURE_DIR;
try { new URL(url); } catch { console.error('CAPTURE_URL must be a valid absolute URL.'); process.exit(1); }
if (!output) { console.error('CAPTURE_DIR must be set.'); process.exit(1); }
const runtime = join(process.env.HOME, '.local/share/omgithub-playwright');
let require;
try { require = createRequire(join(runtime, 'package.json')); }
catch (error) { console.error(`Playwright runtime is unavailable: ${error.message}`); process.exit(75); }
let chromium, captures, config;
try {
  ({ chromium } = require('playwright'));
  captures = require(join(process.env.RUNTIME_DIR || '/home/runner/work/_temp/omgithub-runtime', 'scripts/wip-screenshots.cjs'));
  config = JSON.parse(readFileSync(join(runtime, process.platform === 'darwin' ? 'metal.json' : 'linux.json'), 'utf8'));
} catch (error) { console.error(`Browser setup is unavailable: ${error.message}`); process.exit(75); }
captures.instrument({ chromium });
if (process.platform === 'linux') {
  try { process.env.DISPLAY ||= ':' + readFileSync(join(runtime, 'display'), 'utf8').trim(); }
  catch (error) { console.error(`Browser display is unavailable: ${error.message}`); process.exit(75); }
}
mkdirSync(output, { recursive: true });
let browser;
let exitCode = 0;
try {
  browser = await timed('launch browser', () => chromium.launch({ ...config.browser.launchOptions, timeout: 30000 }).catch(error => { error.exitCode = 75; throw error; }));
  for (const [name, width, height] of [['desktop', 1280, 900], ['mobile', 390, 844]]) {
    const page = await timed(`${name} page`, () => browser.newPage({ viewport: { width, height }, deviceScaleFactor: 1 }).catch(error => { error.exitCode = 75; throw error; }));
    page.setDefaultTimeout(20000);
    const pageErrors = [];
    const badResponses = [];
    page.on('pageerror', error => pageErrors.push(error.message));
    page.on('response', response => {
      if (response.status() >= 400 && new URL(response.url()).origin === new URL(url).origin) badResponses.push({ status: response.status(), url: response.url() });
    });
    let response;
    try {
      response = await timed(`${name} navigation`, () => page.goto(url, { waitUntil: 'load', timeout: 45000 }).catch(error => {
        if (/Timeout|net::|ERR_|Navigation|Target closed|browser has been closed/i.test(`${error.name} ${error.message}`)) error.exitCode = 75;
        throw error;
      }));
    } catch (error) { await page.close().catch(() => {}); throw error; }
    if (!response?.ok()) {
      const status = response?.status();
      const error = new Error(`Preview navigation returned HTTP ${status ?? 'no response'}: ${url}`);
      error.exitCode = !response || [408, 429, 500, 502, 503, 504].includes(status) ? 75 : 1;
      await page.close().catch(() => {});
      throw error;
    }
    await timed(`${name} rendered-content wait`, async () => {
      await page.locator('body').waitFor({ state: 'visible', timeout: 15000 });
      await page.waitForFunction(() => document.fonts.status === 'loaded', undefined, { timeout: 10000 });
      const visibleContent = await page.evaluate(() => {
        const body = document.body;
        const hasText = Boolean(body?.innerText?.trim());
        const hasVisibleMedia = [...(body?.querySelectorAll('canvas, img, video, svg') || [])].some(el => {
          const box = el.getBoundingClientRect();
          return box.width > 0 && box.height > 0;
        });
        return hasText || hasVisibleMedia;
      });
      if (!visibleContent) throw new Error('The page loaded but rendered no visible text or media.');
    });
    if (badResponses.length) {
      const transient = badResponses.some(item => [408, 429, 500, 502, 503, 504].includes(item.status));
      throw Object.assign(new Error(`Same-origin resource failures: ${badResponses.map(item => `${item.status} ${item.url}`).join(', ')}`), { exitCode: transient ? 75 : 1 });
    }
    if (pageErrors.length) throw Object.assign(new Error(`Browser rendering error: ${pageErrors.join('; ')}`), { exitCode: 1 });
    await timed(`${name} screenshot`, () => page.screenshot({ path: join(output, `final-${name}.png`), fullPage: true, timeout: 30000 }).catch(error => {
      if (/Timeout|Target closed|browser has been closed/i.test(`${error.name} ${error.message}`)) error.exitCode = 75;
      throw error;
    }));
    await timed(`${name} page close`, () => page.close());
    console.log(`Saved ${join(output, `final-${name}.png`)} (${width}x${height} viewport)`);
  }
} catch (error) {
  console.error(error);
  exitCode = error.exitCode || (browser?.isConnected() ? 1 : 75);
} finally {
  if (browser) await timed('close owned browser', () => browser.close()).catch(error => { console.error(error); exitCode ||= 75; });
  console.log(`timing total: ${((performance.now() - started) / 1000).toFixed(2)}s`);
}
process.exitCode = exitCode;
NODE
