import { expect, test } from '@playwright/test'
import { fits, open } from './helpers'

test('an exam from the first question to the saved result', async ({ page }) => {
  const errors: string[] = []
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()) })
  page.on('pageerror', (e) => errors.push(e.message))
  await open(page, 'more')
  await page.getByRole('link', { name: 'Экзамены' }).click()
  await page.getByRole('radio', { name: 'Сложный' }).click()
  await page.locator('.li').first().click()
  await expect(page.locator('.tabs')).toHaveCount(0)
  for (let i = 0; i < 20; i++) {
    await expect(page.getByText(`${i + 1} / 20`)).toBeVisible()
    expect(await page.evaluate(() => { const b = document.querySelector('.study-body')!; return b.scrollWidth - b.clientWidth })).toBeLessThanOrEqual(0)
    if (i === 3) { await page.goBack(); await page.getByRole('link', { name: 'Продолжить экзамен' }).click() }
    await page.locator('.option').first().click()
  }
  await expect(page.getByRole('heading', { name: /\d+ из 20/ })).toBeVisible()
  await page.getByRole('button', { name: 'Добавить ошибки в изучение' }).click()
  await expect(page.locator('.toast')).toContainText('Добавлено в изучение')
  await page.getByRole('button', { name: 'Готово' }).click()
  await expect(page.getByRole('heading', { name: 'История' })).toBeVisible()
  await fits(page)
  await page.reload()
  await expect(page.getByRole('heading', { name: 'История' })).toBeVisible()
  expect(errors).toEqual([])
})
