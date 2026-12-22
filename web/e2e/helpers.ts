import { readFileSync } from 'node:fs'
import { expect, type Page } from '@playwright/test'
import type { Core } from '../src/content'
import { exportJson } from '../src/data/transfer'
import type { Grade } from '../src/srs/fsrs'
import { MemoryBackend } from '../src/store/backend'
import { Progress } from '../src/store/progress'
import { Store } from '../src/store/store'

export const core = JSON.parse(readFileSync(new URL('../generated/core.json', import.meta.url), 'utf8')) as Core
const DAY = 86_400_000

/** Three weeks of invented study, made by the app's own code. */
export async function history(days = 20): Promise<string> {
  let now = Date.now() - days * DAY
  const store = new Store(new MemoryBackend())
  const p = new Progress(store, () => now)
  await store.init('seed')
  const ids = core.terms.filter((t) => t.cat === 'comfyui' || t.cat === 'agents').slice(0, 130).map((t) => t.id)
  let roll = 7
  const rnd = () => (roll = (roll * 16807) % 2147483647) / 2147483647
  for (let d = 0; d < days; d++) {
    if (d === 6) { now += DAY; continue }
    for (const id of ids.slice(d * 6, d * 6 + 6)) { p.answer(id, 3, 'classic', 9000); now += 20_000 }
    for (const [id, c] of [...p.cards]) if (c.due <= now + 3_600_000 * 8) { p.answer(id, (rnd() < 0.14 ? 1 : rnd() < 0.2 ? 2 : rnd() < 0.85 ? 3 : 4) as Grade, 'classic', 5000 + rnd() * 9000); now += 9000 }
    now += DAY - 1_800_000
  }
  now = Date.now() - 3_600_000
  for (const id of ids.slice(0, 5)) p.setFavorite(id, true)
  p.setNote(ids[2]!, 'Проверить на своём графе: два прохода, второй с меньшим denoise.')
  p.set('trackId', core.tracks[0]!.id)
  p.openArticle(core.articles[3]!.id, 0.4)
  p.readArticle(core.articles[0]!.id)
  p.finishDiagram(core.diagrams[0]!.id)
  return exportJson(store.everything())
}

export async function open(page: Page, path = 'today', prefs: object = {}) {
  await page.addInitScript((p) => { if (!localStorage.getItem('latent.prefs')) localStorage.setItem('latent.prefs', JSON.stringify(p)) }, { lang: 'ru', theme: 'light', installHidden: true, ...prefs })
  await page.goto(`./#/${path}`)
  await expect(page.locator('main')).toBeVisible()
}
export async function load(page: Page, json: string) {
  await page.goto('./#/settings')
  await page.locator('input[type=file]').setInputFiles({ name: 'latent.json', mimeType: 'application/json', buffer: Buffer.from(json) })
  await expect(page.locator('.toast')).toContainText(/Загружено|loaded/)
}
/** The page never gets wider than the phone. */
export const fits = async (page: Page) => expect(await page.evaluate(() => { const m = document.querySelector('main')!; return m.scrollWidth - m.clientWidth })).toBeLessThanOrEqual(0)
