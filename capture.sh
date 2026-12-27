#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

: "${CAPTURE_URL:?Set CAPTURE_URL}" 
: "${CAPTURE_DIR:?Set CAPTURE_DIR}"
mkdir -p "$CAPTURE_DIR"

TIMEFMT='capture.sh %R seconds'
time node <<'NODE'
const { createRequire } = require('node:module');
const { mkdirSync } = require('node:fs');
const runtime = require('node:path').join(process.env.HOME, '.local/share/omgithub-playwright');
const requireLocal = createRequire(require('node:path').join(runtime, 'package.json'));
const { chromium } = requireLocal('playwright');
const fs = require('node:fs');
const path = require('node:path');
const config = JSON.parse(fs.readFileSync(path.join(runtime, process.platform === 'darwin' ? 'metal.json' : 'linux.json'), 'utf8'));
if (process.platform === 'linux') process.env.DISPLAY ||= ':' + fs.readFileSync(path.join(runtime, 'display'), 'utf8').trim();
const url = process.env.CAPTURE_URL;
const output = process.env.CAPTURE_DIR;
mkdirSync(output, { recursive: true });
let browser;
(async () => {
  try {
    browser = await chromium.launch({ ...config.browser.launchOptions, timeout: 30000 });
  } catch (error) {
    console.error(error);
    process.exit(75);
  }
  let failure = null;
  try {
    for (const [name, width, height] of [['desktop', 1440, 900], ['mobile', 390, 844]]) {
      const page = await browser.newPage({ viewport: { width, height } });
      const pageErrors = [];
      page.on('pageerror', error => pageErrors.push(error.message));
      let response;
      try {
        response = await page.goto(url, { waitUntil: 'load', timeout: 45000 });
      } catch (error) {
        console.error(error);
        process.exit(75);
      }
      if (!response || !response.ok()) {
        console.error(`Capture navigation failed: HTTP ${response?.status() || 'none'}`);
        failure = response && [408,429,500,502,503,504].includes(response.status()) ? 75 : 1;
        break;
      }
      await page.locator('body').waitFor({ state: 'visible', timeout: 30000 });
      await page.waitForTimeout(3500);
      await page.screenshot({ path: path.join(output, `final-${name}.png`), fullPage: true, timeout: 30000 });
      if (pageErrors.length) {
        console.error(`Page errors (${name}): ${pageErrors.join('; ')}`);
        failure ||= 1;
      }
      await page.close();
    }
  } catch (error) {
    console.error(error);
    if (error.name === 'TimeoutError' || error.message?.includes('browser')) failure = 75;
    else failure = 1;
  } finally {
    await browser?.close().catch(() => {});
  }
  process.exit(failure || 0);
})();
NODE
