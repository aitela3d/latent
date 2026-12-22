/** A study day starts at 04:00 local time, so a late evening still counts for that evening. */
const ROLLOVER = 4
const pad = (n: number) => String(n).padStart(2, '0')

export function dayStart(now: number): number {
  // Four real hours back, then the local date of that moment, like StudyDay in the Mac app.
  const d = new Date(now - ROLLOVER * 3_600_000)
  return atRollover(d.getFullYear(), d.getMonth(), d.getDate())
}
/** Four hours after midnight: on the night the clocks change it is not 04:00 on the wall, the same as on the Mac. */
const atRollover = (y: number, m: number, d: number) => new Date(y, m, d).getTime() + ROLLOVER * 3_600_000
export function dayEnd(now: number): number {
  const d = new Date(dayStart(now))
  return new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1, d.getHours(), d.getMinutes()).getTime()
}
/** "2026-12-14" for the study day of this moment. */
export function dayKey(now: number): string {
  const d = new Date(dayStart(now))
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}
/** Days since 1970 for a key; the time zone does not matter. */
export const dayNumber = (key: string): number => Math.round(Date.parse(`${key}T00:00:00Z`) / 86_400_000)

export interface Streak { current: number; best: number; today: boolean }
export function streakOf(goalDays: Iterable<string>, todayKey: string): Streak {
  const days = new Set([...goalDays].map(dayNumber).filter(Number.isFinite))
  const today = dayNumber(todayKey)
  const counted = days.has(today)
  let current = 0
  for (let d = counted ? today : today - 1; days.has(d); d--) current++
  let best = current
  let run = 0
  let prev = NaN
  for (const d of [...days].sort((a, b) => a - b)) {
    run = d === prev + 1 ? run + 1 : 1
    best = Math.max(best, run)
    prev = d
  }
  return { current, best, today: counted }
}
