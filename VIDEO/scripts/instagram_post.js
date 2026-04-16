const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

function getStorageStatePath(profileDir) {
  return path.join(profileDir, 'storage-state.json');
}

async function launchInstagramBrowser(headless) {
  const sharedOptions = {
    headless,
    args: ['--start-maximized', '--no-sandbox']
  };

  try {
    return await chromium.launch({
      ...sharedOptions,
      channel: 'chrome'
    });
  } catch (error) {
    console.log(JSON.stringify({
      status: 'launcher-warning',
      message: `Chrome channel launch failed, falling back to bundled Chromium. ${error.message}`
    }));

    return chromium.launch(sharedOptions);
  }
}

async function createInstagramContext(browser, storageStatePath) {
  const contextOptions = {
    viewport: null
  };

  if (fs.existsSync(storageStatePath)) {
    contextOptions.storageState = storageStatePath;
  }

  return browser.newContext(contextOptions);
}

function parseArgs(argv) {
  const parsed = {};

  for (let index = 0; index < argv.length; index += 1) {
    const token = argv[index];
    if (!token.startsWith('--')) {
      continue;
    }

    const key = token.slice(2);
    const next = argv[index + 1];
    if (!next || next.startsWith('--')) {
      parsed[key] = true;
      continue;
    }

    parsed[key] = next;
    index += 1;
  }

  return parsed;
}

function ensureAbsolute(targetPath) {
  return path.isAbsolute(targetPath) ? targetPath : path.resolve(process.cwd(), targetPath);
}

function normalizeWhitespace(value) {
  return String(value || '').replace(/\r\n/g, '\n').replace(/[ \t]+\n/g, '\n').trim();
}

function buildCaption(args) {
  const explicitCaption = normalizeWhitespace(args.caption || '');
  if (explicitCaption) {
    const hashtags = normalizeWhitespace(args.hashtags || '');
    return hashtags ? `${explicitCaption}\n\n${hashtags}` : explicitCaption;
  }

  const productName = normalizeWhitespace(args.productName || 'Product');
  const shopName = normalizeWhitespace(args.shopName || 'Swastik Machinery Copn');
  const phoneNumber = normalizeWhitespace(args.phoneNumber || '');
  const hashtags = normalizeWhitespace(
    args.hashtags || '#manufacturing #machinery #industrialmachine #instagramreels #swastikmachinery'
  );

  const lines = [
    `${productName} machine in action.`,
    'Fast operation, clean output, and reliable performance for production work.',
    '',
    `For enquiry and orders: ${shopName}`
  ];

  if (phoneNumber) {
    lines.push(`WhatsApp ${phoneNumber}`);
  }

  if (hashtags) {
    lines.push('', hashtags);
  }

  return lines.join('\n');
}

async function clickButtonByText(page, buttonTexts, timeoutMs) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    for (const text of buttonTexts) {
      const matcher = new RegExp(escapeRegExp(text), 'i');
      const candidates = [
        page.getByRole('button', { name: matcher }).first(),
        page.locator('button').filter({ hasText: matcher }).first(),
        page.locator('[role="button"]').filter({ hasText: matcher }).first(),
        page.getByText(new RegExp(`^${escapeRegExp(text)}$`, 'i')).first()
      ];

      for (const locator of candidates) {
        if (await locator.count()) {
          try {
            await locator.click({ timeout: 1000 });
            return true;
          } catch (error) {
          }
        }
      }
    }
    await page.waitForTimeout(500);
  }

  return false;
}

function escapeRegExp(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

async function waitForAny(page, selectors, timeoutMs) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    for (const selector of selectors) {
      const locator = page.locator(selector).first();
      if (await locator.count()) {
        return locator;
      }
    }
    await page.waitForTimeout(500);
  }

  throw new Error(`Timed out waiting for selectors: ${selectors.join(', ')}`);
}

async function dismissCommonPopups(page) {
  const dismissButtons = ['Not Now', 'Cancel'];
  for (const label of dismissButtons) {
    const button = page.getByRole('button', { name: new RegExp(`^${escapeRegExp(label)}$`, 'i') }).first();
    if (await button.count()) {
      try {
        await button.click({ timeout: 1000 });
      } catch (error) {
      }
    }
  }
}

async function ensureLoggedIn(page) {
  await page.goto('https://www.instagram.com/', { waitUntil: 'domcontentloaded' });
  await page.waitForTimeout(2000);
  await dismissCommonPopups(page);

  if (page.url().includes('/accounts/login')) {
    throw new Error('Instagram session not logged in. Run setup-login first.');
  }

  const loginField = page.locator('input[name="username"]').first();
  if (await loginField.count()) {
    throw new Error('Instagram session not logged in. Run setup-login first.');
  }
}

async function uploadVideo(page, videoPath, caption) {
  await page.goto('https://www.instagram.com/create/select/', { waitUntil: 'domcontentloaded' });
  await page.waitForTimeout(2000);
  await dismissCommonPopups(page);

  const fileInput = await waitForAny(page, [
    'input[type="file"]',
    'input[accept*="video"]'
  ], 30000);

  await fileInput.setInputFiles(videoPath);
  await page.waitForTimeout(3000);

  const nextClicked = await clickButtonByText(page, ['Next'], 60000);
  if (!nextClicked) {
    throw new Error('Could not find the first Next button after selecting the reel.');
  }

  await page.waitForTimeout(1500);

  const secondNextClicked = await clickButtonByText(page, ['Next'], 60000);
  if (!secondNextClicked) {
    throw new Error('Could not find the second Next button after video processing.');
  }

  await page.waitForTimeout(1500);

  const captionField = await waitForAny(page, [
    'textarea[aria-label*="Write a caption"]',
    'div[aria-label*="Write a caption"][contenteditable="true"]',
    'div[contenteditable="true"]'
  ], 60000);

  await captionField.click();
  await captionField.fill(caption);

  const shareClicked = await clickButtonByText(page, ['Share'], 60000);
  if (!shareClicked) {
    throw new Error('Could not find the Share button.');
  }

  await page.waitForURL(/instagram\.com\//, { timeout: 180000 });
  await page.waitForTimeout(5000);
}

async function waitForLoginCompletion(page, context, storageStatePath) {
  const deadline = Date.now() + 10 * 60 * 1000;

  while (Date.now() < deadline) {
    const cookies = await context.cookies();
    const hasSessionCookie = cookies.some((cookie) => cookie.name === 'sessionid');
    const isLoginPage = page.url().includes('/accounts/login');

    if (hasSessionCookie && !isLoginPage) {
      await context.storageState({ path: storageStatePath });
      return;
    }

    await page.waitForTimeout(1000);
  }

  throw new Error('Timed out waiting for Instagram login to complete.');
}

async function setupLogin(browser, profileDir) {
  const storageStatePath = getStorageStatePath(profileDir);
  const context = await createInstagramContext(browser, storageStatePath);
  const page = await context.newPage();
  await page.goto('https://www.instagram.com/accounts/login/', { waitUntil: 'domcontentloaded' });
  console.log(JSON.stringify({
    status: 'awaiting-login',
    message: 'Sign in to Instagram in the opened browser window. The session will be saved automatically after login succeeds.'
  }));

  await waitForLoginCompletion(page, context, storageStatePath);
  console.log(JSON.stringify({
    status: 'login-saved',
    message: 'Instagram login saved successfully.'
  }));
  await context.close();
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  const mode = args.mode || 'post';
  const profileDir = ensureAbsolute(args.profileDir || path.join(process.cwd(), '.instagram-session'));
  const storageStatePath = getStorageStatePath(profileDir);
  const headless = args.headless === 'true';

  fs.mkdirSync(profileDir, { recursive: true });

  const browser = await launchInstagramBrowser(headless);

  try {
    if (mode === 'setup-login') {
      await setupLogin(browser, profileDir);
      return;
    }

    const videoPath = ensureAbsolute(args.videoPath || '');
    if (!videoPath || !fs.existsSync(videoPath)) {
      throw new Error(`Video path not found: ${videoPath}`);
    }

    if (!fs.existsSync(storageStatePath)) {
      throw new Error('Instagram login session not found. Run setup-login first.');
    }

    const caption = buildCaption(args);
    const context = await createInstagramContext(browser, storageStatePath);
    const page = await context.newPage();

    await ensureLoggedIn(page);
    await uploadVideo(page, videoPath, caption);
    await context.storageState({ path: storageStatePath });
    await context.close();

    console.log(JSON.stringify({
      status: 'posted',
      videoPath,
      caption
    }));
  } finally {
    await browser.close();
  }
}

main().catch((error) => {
  console.error(JSON.stringify({
    status: 'error',
    message: error.message
  }));
  process.exit(1);
});
