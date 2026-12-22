import { test } from '@playwright/test'
import { history, load, open } from './helpers'

/** The pictures of the README: README=<folder> npx playwright test readme */
const { README } = process.env
test.skip(!README)
test('pictures', async ({ page }) => {
  await open(page, 'today', { theme: 'dark', lang: 'en', motion: false })
  await load(page, await history())
  await page.waitForTimeout(3500)
  for (const [name, path] of Object.entries({ today: 'today', term: 'term/agent', diagram: 'diagram/mcp-architecture' })) {
    await page.goto(`./#/${path}`)
    await page.waitForTimeout(500)
    await page.screenshot({ path: `${README}/phone-${name}.png` })
  }
  await page.goto('./#/today')
  await page.getByRole('button', { name: 'Start session' }).click()
  for (let i = 0; i < 12 && !(await page.locator('.front').isVisible()); i++) {
    const skip = page.getByRole('button', { name: 'Skip' })
    if (await skip.isVisible()) await skip.click()
    else if (await page.locator('.option').first().isVisible()) { await page.locator('.option').first().click(); await page.getByRole('button', { name: 'Next' }).click() } else await page.getByRole('button', { name: 'Got it' }).click()
  }
  await page.locator('.front').click()
  await page.waitForTimeout(500)
  await page.screenshot({ path: `${README}/phone-card.png` })
})
