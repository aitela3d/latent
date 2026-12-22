import { test } from '@playwright/test'
import { history, load, open } from './helpers'

/** Pictures of every screen for a look with own eyes: SHOTS=<folder> [ONLY=term,flow] npx playwright test shots */
const { SHOTS, ONLY } = process.env
const PAGES: Record<string, string> = {
  today: 'today', topics: 'topics', topic: 'topic/comfyui', track: 'track/self-checking-pipelines', term: 'term/agent', term2: 'term/lora', search: 'search', articles: 'articles', article: 'article/agents-harness',
  diagrams: 'diagrams', flow: 'diagram/mcp-architecture', flow4: 'diagram/attention-weights', stack: 'diagram/context-window-contents', matrix: 'diagram/saas-paas-iaas', compare: 'diagram/gpu-memory', sequence: 'diagram/diffusion-forward-reverse', library: 'library', exams: 'exams', settings: 'settings', more: 'more',
}
test.skip(!SHOTS)
for (const theme of ['light', 'dark']) for (const lang of ['ru', 'en']) test(`${theme} ${lang}`, async ({ page }) => {
  test.setTimeout(90_000)
  page.on('console', (m) => { if (m.type() === 'error') console.log('console:', m.text()) })
  page.on('pageerror', (e) => console.log('error:', e.message))
  await open(page, 'today', { theme, lang, motion: false })
  await load(page, await history())
  for (const [name, path] of Object.entries(PAGES)) {
    if (ONLY && !ONLY.split(',').includes(name)) continue
    await page.goto(`./#/${path}`)
    await page.waitForTimeout(350)
    // The whole page, not one screen: the window is stretched for the picture.
    const { height, wide } = await page.evaluate(() => { const m = document.querySelector('main')!; return { height: m.scrollHeight + 60, wide: m.scrollWidth - m.clientWidth } })
    if (wide > 0) console.log(name, theme, lang, 'is wider than the screen by', wide)
    await page.setViewportSize({ width: 390, height: Math.min(Math.max(height, 844), 2400) })
    await page.waitForTimeout(100)
    await page.screenshot({ path: `${SHOTS}/${name}-${theme}-${lang}.png`, scale: 'css' })
    await page.setViewportSize({ width: 390, height: 844 })
  }
})

/** Screens that need a few taps to get to. */
for (const theme of ['light', 'dark']) for (const lang of ['ru', 'en']) test(`exam ${theme} ${lang}`, async ({ page }) => {
  await open(page, 'exams', { theme, lang, motion: false })
  await page.locator('.li').first().click()
  await page.screenshot({ path: `${SHOTS}/exam1-${theme}-${lang}.png`, scale: 'css' })
  for (let i = 0; i < 20; i++) {
    if (i === 2) await page.screenshot({ path: `${SHOTS}/exam2-${theme}-${lang}.png`, scale: 'css' })
    await page.locator('.option').first().click()
  }
  await page.screenshot({ path: `${SHOTS}/examresult-${theme}-${lang}.png`, scale: 'css' })
})
