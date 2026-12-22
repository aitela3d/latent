import { expect, test } from '@playwright/test'
import { core, fits, history, load, open } from './helpers'

test('every page opens, fits the phone and says nothing in the console', async ({ page }) => {
  test.setTimeout(90_000)
  const trouble: string[] = []
  page.on('console', (m) => { if (m.type() === 'error' || m.type() === 'warning') trouble.push(m.text()) })
  page.on('pageerror', (e) => trouble.push(e.message))
  await open(page)
  const paths = ['topics', 'search', 'articles', 'diagrams', 'library', 'settings', 'more', 'track/self-checking-pipelines',
    ...core.categories.map((c) => `topic/${c.id}`), ...core.articles.map((a) => `article/${a.id}`), ...core.diagrams.map((d) => `diagram/${d.id}`), ...core.terms.filter((_, i) => i % 19 === 0).map((t) => `term/${t.id}`)]
  for (const path of paths) {
    await page.evaluate((p) => { location.hash = `#/${p}` }, path)
    await expect(page.locator('h1').first()).toBeVisible()
    await expect(page.locator('.loading')).toHaveCount(0)
    const wide = await page.evaluate(() => { const m = document.querySelector('main')!; return m.scrollWidth - m.clientWidth })
    expect(wide, path).toBeLessThanOrEqual(0)
    expect(await page.getByText('Не найдено').count(), path).toBe(0)
  }
  expect(trouble).toEqual([])
})

test('a term from an article opens in a sheet, the way back keeps the place', async ({ page }) => {
  await open(page, 'articles')
  await page.getByRole('link', { name: /Harness: почему/ }).click()
  await expect(page.locator('.reader')).toBeVisible()
  const link = page.locator('.term-link').nth(4)
  await link.scrollIntoViewIfNeeded()
  const before = await page.evaluate(() => document.querySelector('main')!.scrollTop)
  expect(before).toBeGreaterThan(100)
  await link.click()
  const sheet = page.getByRole('dialog')
  await expect(sheet).toBeVisible()
  if (process.env.SHOTS) { await page.waitForTimeout(400); await page.screenshot({ path: `${process.env.SHOTS}/sheet.png`, scale: 'css' }) }
  await sheet.getByRole('button', { name: 'В избранное' }).click()
  await sheet.getByRole('link', { name: 'Открыть' }).click()
  await expect(page.getByRole('button', { name: 'Убрать из избранного' })).toBeVisible()
  expect(await page.evaluate(() => document.querySelector('main')!.scrollTop)).toBe(0)
  await page.getByRole('button', { name: 'Назад' }).click()
  await expect(page.locator('.reader')).toBeVisible()
  await expect.poll(() => page.evaluate(() => document.querySelector('main')!.scrollTop)).toBeGreaterThan(before - 40)
})

test('search, depths, note, language', async ({ page }) => {
  await open(page, 'search')
  await page.getByRole('searchbox').fill('квантовани')
  await expect(page.locator('.li').first()).toContainText('Quantization')
  await page.locator('.li').first().click()
  await page.getByRole('radio', { name: 'К ядру' }).click()
  await expect(page.locator('.card .rich').first()).toBeVisible()
  await page.getByRole('textbox', { name: 'Заметка' }).fill('моя мысль')
  await page.getByRole('button', { name: 'Назад' }).click()
  await expect(page.getByRole('searchbox')).toHaveValue('квантовани')
  await page.goto('./#/library')
  await page.getByRole('radio', { name: /Заметки/ }).click()
  await expect(page.locator('.li')).toContainText('моя мысль')
  await page.goto('./#/settings')
  await page.getByRole('radio', { name: 'English' }).click()
  await expect(page.getByRole('heading', { name: 'Settings' })).toBeVisible()
  await expect(page.locator('html')).toHaveAttribute('lang', 'en')
})

test('a copy saves everything and comes back', async ({ page }) => {
  await open(page)
  await load(page, await history())
  await page.evaluate(() => { Object.defineProperty(navigator, 'canShare', { value: undefined }) })
  const wait = page.waitForEvent('download')
  await page.getByRole('button', { name: /Сохранить копию/ }).click()
  const file = await (await wait).path()
  await page.getByRole('button', { name: 'Стереть всё на этом устройстве' }).click()
  await page.getByRole('button', { name: 'Стереть', exact: true }).click()
  await expect(page.locator('.toast')).toContainText('стёрт')
  await page.goto('./#/library')
  await expect(page.getByText('Отмечай термины')).toBeVisible()
  await page.goto('./#/settings')
  await page.locator('input[type=file]').setInputFiles(file)
  await expect(page.locator('.toast')).toContainText('Загружено')
  await page.goto('./#/library')
  await expect(page.locator('.li')).toHaveCount(5)
  await fits(page)
})
