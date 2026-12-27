// Opens a browser with what this machine already has; installs nothing.
// Run it to see what works: node browser.mjs. Import openBrowser to use it.
import { existsSync, readdirSync, realpathSync } from "node:fs";
import { createRequire } from "node:module";
import { homedir } from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const PACKAGES = ["playwright", "playwright-core", "@playwright/test"];
const BROWSER_CACHES = [
  process.env.PLAYWRIGHT_BROWSERS_PATH,
  path.join(homedir(), "Library/Caches/ms-playwright"),
  path.join(homedir(), ".cache/ms-playwright"),
  process.env.LOCALAPPDATA && path.join(process.env.LOCALAPPDATA, "ms-playwright"),
].filter(Boolean);
const EXECUTABLES = ["chrome-headless-shell", "chrome-headless-shell.exe", "headless_shell"];

const listFolders = (folder) =>
  existsSync(folder) ? readdirSync(folder).map((name) => path.join(folder, name)) : [];

// The repo's own Playwright first, then a copy npx left behind.
const findPlaywrights = () => {
  const npxCaches = [
    path.join(homedir(), ".npm/_npx"),
    process.env.LOCALAPPDATA && path.join(process.env.LOCALAPPDATA, "npm-cache/_npx"),
  ].filter(Boolean);
  const found = [];
  for (const folder of [process.cwd(), ...npxCaches.flatMap(listFolders)]) {
    const require = createRequire(path.join(folder, "index.js"));
    for (const name of PACKAGES) {
      try {
        found.push({ file: require.resolve(name), require });
        break;
      } catch {
        // Not in this folder: look in the next one.
      }
    }
  }
  return found;
};

// Playwright looks for one exact Chromium build; a neighbouring build works too, newest first.
const findChromiums = () =>
  BROWSER_CACHES.flatMap(listFolders)
    .filter((folder) => path.basename(folder).startsWith("chromium_headless_shell-"))
    .sort((a, b) => Number(b.split("-").at(-1)) - Number(a.split("-").at(-1)))
    .flatMap(listFolders)
    .flatMap((folder) => EXECUTABLES.map((name) => path.join(folder, name)))
    .filter((file) => existsSync(file));

const launchFirst = async () => {
  const errors = [];
  const options = [{}, ...findChromiums().map((executablePath) => ({ executablePath })), { channel: "chrome" }];
  for (const playwright of findPlaywrights()) {
    for (const option of options) {
      try {
        const browser = await playwright.require(playwright.file).chromium.launch(option);
        return { browser, name: `Playwright from ${playwright.file}, Chromium ${browser.version()}` };
      } catch (error) {
        errors.push(String(error.message).split("\n")[0]);
      }
    }
  }
  throw new Error(`no working Playwright: ${errors.at(-1) ?? "the package is not on this machine"}`);
};

export const openBrowser = async () => (await launchFirst()).browser;

if (process.argv[1] && realpathSync(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const { browser, name } = await launchFirst();
    console.log(name);
    await browser.close();
  } catch (error) {
    console.log(error.message);
    process.exitCode = 1;
  }
}
