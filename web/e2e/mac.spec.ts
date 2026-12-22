import { expect, test } from '@playwright/test'
import { KEY } from '../tests/hub'
import { open } from './helpers'

/** Run by scripts/e2e_sync.sh together with SyncEndToEndTests of the Mac app. */
const { HUB } = process.env
test.skip(!HUB)

test('what was done on the Mac arrives, what is done here goes back', async ({ page }) => {
  test.setTimeout(80_000)
  const files = async () => Object.keys(await (await fetch(`${HUB}/files`)).json())
  // The Mac writes two months: old answers and today's marks.
  await expect.poll(async () => (await files()).length, { timeout: 50_000 }).toBe(2)
  await page.route('https://api.github.com/**', async (route) => {
    const r = route.request()
    const url = new URL(r.url())
    // Without If-None-Match: a test cannot play back the answer 304. The unit tests cover it.
    const answer = await fetch(HUB + url.pathname + url.search, { method: r.method(), headers: { authorization: r.headers().authorization ?? '' }, ...(r.postData() ? { body: r.postData()! } : {}) })
    await route.fulfill({ status: answer.status, headers: { ...Object.fromEntries(answer.headers), 'access-control-allow-origin': '*', 'access-control-expose-headers': 'etag' }, body: Buffer.from(await answer.arrayBuffer()) })
  })
  await open(page, 'settings')
  await page.getByLabel('Ключ GitHub').fill('wrong-key-0000000000000000')
  await page.getByRole('button', { name: 'Подключить' }).click()
  await expect(page.getByRole('alert')).toContainText('Ключ больше не действует')
  await page.getByLabel('Ключ GitHub').fill(KEY)
  await page.getByRole('button', { name: 'Подключить' }).click()
  await expect(page.getByText('Синхронизировано только что')).toBeVisible()
  await page.goto('./#/library')
  await expect(page.locator('.li')).toContainText('LoRA')
  await page.goto('./#/term/cfg')
  await expect(page.getByRole('textbox', { name: 'Заметка' })).toHaveValue('заметка с Mac')

  await page.goto('./#/today')
  await expect(page.locator('.today-nums')).toContainText('4')
  await page.getByRole('button', { name: 'Начать занятие' }).click()
  for (let i = 0; i < 40 && !(await page.getByText('Занятие окончено').isVisible()); i++) {
    if (await page.getByRole('button', { name: 'Пропустить' }).isVisible()) await page.getByRole('button', { name: 'Пропустить' }).click()
    else if (await page.locator('.option').first().isVisible()) { await page.locator('.option').first().click(); await page.getByRole('button', { name: 'Дальше' }).click() }
    else if (await page.getByRole('button', { name: 'Понятно, дальше' }).isVisible()) await page.getByRole('button', { name: 'Понятно, дальше' }).click()
    else { await page.locator('.front').click(); await page.locator('.grade.g3').click() }
  }
  await page.goto('./#/settings')
  await page.getByRole('button', { name: 'Синхронизировать сейчас' }).click()
  await expect.poll(async () => new Set((await files()).map((x) => x.split('/')[1])).size).toBe(2)
  if (process.env.SHOTS) { await page.getByText('Синхронизировано только что').scrollIntoViewIfNeeded(); await page.screenshot({ path: `${process.env.SHOTS}/sync-on.png`, scale: 'css' }) }
})
