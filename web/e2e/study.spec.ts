import { expect, test, type Page } from '@playwright/test'
import { fits, history, load, open } from './helpers'

const shot = async (page: Page, name: string) => { if (process.env.SHOTS) await page.screenshot({ path: `${process.env.SHOTS}/${name}.png`, scale: 'css' }) }
const button = (page: Page, name: string | RegExp) => page.getByRole('button', { name, exact: typeof name === 'string' })

test('a first day: ten new terms, saved after every answer', async ({ page }) => {
  await open(page)
  await expect(page.locator('.today-nums')).toContainText('10')
  await button(page, 'Начать занятие').click()
  await expect(page.locator('.tabs')).toHaveCount(0)
  await expect(page.locator('.study')).toContainText('Знакомство')
  await expect(page.locator('.face')).toContainText('Пример')
  await shot(page, 'study-intro')
  await fits(page)
  let asked = 0
  for (let i = 0; i < 60 && !(await page.getByText('Занятие окончено').isVisible()); i++) {
    if (await button(page, 'Понятно, дальше').isVisible()) await button(page, 'Понятно, дальше').click()
    else if (await button(page, 'Пропустить').isVisible()) await button(page, 'Пропустить').click()
    else {
      await page.locator('.front').click()
      if (!asked++) {
        await shot(page, 'study-back')
        // The buttons promise the interval, as in the Mac app: 1, 6 and 10 minutes for a new card.
        await expect(page.locator('.grade.g1')).toContainText('1 мин')
        await expect(page.locator('.grade.g3')).toContainText('10 мин')
      }
      await page.locator('.grade.g3').click()
    }
  }
  await expect(page.getByText('Занятие окончено')).toBeVisible()
  await expect(page.locator('.sum-grid')).toContainText('100')
  await expect(page.getByText('Цель дня выполнена')).toBeVisible()
  await shot(page, 'study-summary')
  await button(page, 'Готово').click()
  await expect(page.getByText('На сегодня всё сделано')).toBeVisible()
  await page.reload()
  await expect(page.getByText('Сегодня засчитано')).toBeVisible()
  await button(page, 'Ещё 5 новых').click()
  await expect(page.locator('.study')).toContainText('Знакомство')
})

test('a session waits while the user looks something up, and can be left', async ({ page }) => {
  await open(page)
  await button(page, 'Начать занятие').click()
  await button(page, 'Понятно, дальше').click()
  await page.goto('./#/search')
  await page.goto('./#/today')
  await page.getByRole('link', { name: 'Продолжить занятие' }).click()
  await expect(page.locator('.study')).toBeVisible()
  await button(page, 'Завершить').click()
  await expect(page.getByRole('link', { name: 'Продолжить занятие' })).toHaveCount(0)
  await expect(button(page, 'Начать занятие')).toBeVisible()
})

test('reviews mix cards, quizzes and a warm-up', async ({ page }) => {
  test.setTimeout(60_000)
  await open(page)
  await load(page, await history())
  await page.goto('./#/today')
  await button(page, 'Начать занятие').click()
  const seen = new Set<string>()
  for (let i = 0; i < 120 && !(await page.getByText('Занятие окончено').isVisible()); i++) {
    if (await page.getByText('Разминка: найди пары').isVisible()) {
      await shot(page, 'study-match')
      const names = await page.locator('.study .tag').count()
      expect(names).toBe(5)
      // Try every description for every term until all are paired.
      for (let k = 0; k < 5; k++) {
        await page.locator('.study .tag').nth(k).click()
        for (let n = 0; n < 5; n++) {
          const o = page.locator('.option').nth(n)
          if (await o.isDisabled()) continue
          await o.click()
          if (await page.locator('.study .tag').nth(k).isDisabled()) break
        }
      }
      seen.add('match')
      await expect(page.getByText('Занятие окончено')).toBeVisible()
    } else if (await button(page, 'Понятно, дальше').isVisible()) { seen.add('intro'); await button(page, 'Понятно, дальше').click() }
    else if (await page.locator('.option').first().isVisible()) {
      const first = !seen.has('quiz')
      if (first) await shot(page, 'study-quiz')
      seen.add('quiz')
      await page.locator('.option').nth(1).click()
      await expect(page.locator('.option.right')).toHaveCount(1)
      if (first) await shot(page, 'study-quiz-answer')
      await button(page, 'Дальше').click()
    } else { if (!seen.has('classic')) await shot(page, 'study-front'); seen.add('classic'); await page.locator('.front').click(); await page.locator('.grade.g3').click() }
  }
  expect([...seen].sort()).toEqual(['classic', 'intro', 'match', 'quiz'])
})
