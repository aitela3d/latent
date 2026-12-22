import { expect, test } from '@playwright/test'
import { open } from './helpers'

test('opens and works without the network after the first visit', async ({ page, context }) => {
  await open(page, 'settings')
  await expect(page.getByText('Готово к работе без интернета')).toBeVisible({ timeout: 20_000 })
  // Only our own folder is served by the worker: another app lives at the same address.
  expect(await page.evaluate(async () => (await navigator.serviceWorker.getRegistrations()).map((r) => new URL(r.scope).pathname))).toEqual(['/latent/'])
  expect(await page.evaluate(async () => (await caches.keys()).every((k) => k.startsWith('latent')))).toBe(true)
  await context.setOffline(true)
  await page.reload()
  await expect(page.getByRole('heading', { name: 'Настройки' })).toBeVisible()
  for (const path of ['article/agents-harness', 'term/lora', 'diagram/mcp-architecture']) {
    await page.goto(`./#/${path}`)
    await expect(page.locator('.loading')).toHaveCount(0)
    await expect(page.locator('.empty')).toHaveCount(0)
  }
})
