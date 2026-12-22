/**
 * FSRS-6 exactly as the Mac app computes it (Latent/SRS/Scheduler.swift on top of swift-fsrs 6.0.0): default weights,
 * steps 1 and 10 minutes, relearning 10 minutes, at most 365 days, fuzz on. ts-fsrs is not used because its
 * random spread of intervals differs, and the same answer would give another date than on the Mac.
 */
export type Grade = 1 | 2 | 3 | 4
/** 0 new, 1 learning, 2 review, 3 relearning. */
export type State = 0 | 1 | 2 | 3
export interface Card {
  due: number
  stability: number
  difficulty: number
  elapsed: number
  scheduled: number
  step: number
  reps: number
  lapses: number
  state: State
  /** 0: never answered. */
  last: number
}

export const MINUTE = 60_000
export const DAY = 86_400_000
export const MAX_INTERVAL = 365
export const LEECH_LAPSES = 6
const LEARNING = [1, 10]
const RELEARNING = [10]
const W = [0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194, 0.001, 1.8722, 0.1666, 0.796, 1.4835, 0.0614, 0.2629, 1.6483, 0.6014, 1.8729, 0.5425, 0.0912, 0.0658, 0.1542] as const
const S_MIN = 0.001
const S_MAX = 36500

const fixed = (x: number) => Number(x.toFixed(8))
const clamp = (x: number, lo: number, hi: number) => Math.min(Math.max(x, lo), hi)
const DECAY = -W[20]
const FACTOR = fixed(Math.exp(Math.log(0.9) / DECAY) - 1)

export const newCard = (now: number): Card => ({ due: now, stability: 0, difficulty: 0, elapsed: 0, scheduled: 0, step: 0, reps: 0, lapses: 0, state: 0, last: 0 })

const initDifficulty = (g: Grade) => fixed(W[4] - Math.exp((g - 1) * W[5]) + 1)
function nextDifficulty(d: number, g: Grade): number {
  const moved = d + fixed((-(W[6] * (g - 3)) * (10 - d)) / 9)
  return clamp(fixed(W[7] * initDifficulty(4) + (1 - W[7]) * moved), 1, 10)
}
/** Chance to recall after `days` without a review. */
export const recall = (days: number, stability: number) => fixed(Math.pow(1 + (FACTOR * days) / stability, DECAY))

function nextMemory(s: number, d: number, days: number, g: Grade): { stability: number; difficulty: number } | null {
  if (days < 0) return null
  if (!d && !s) return { stability: Math.max(W[g - 1]!, 0.1), difficulty: clamp(initDifficulty(g), 1, 10) }
  if (d < 1 || s < S_MIN) return null
  const r = recall(days, s)
  let stability: number
  if (days === 0) {
    const grow = Math.pow(s, -W[19]) * Math.exp(W[17] * (g - 3 + W[18]))
    stability = fixed(clamp(s * (g >= 2 ? Math.max(grow, 1) : grow), S_MIN, S_MAX))
  } else if (g === 1) {
    const fail = fixed(clamp(W[11] * Math.pow(d, -W[12]) * (Math.pow(s + 1, W[13]) - 1) * Math.exp((1 - r) * W[14]), S_MIN, S_MAX))
    stability = clamp(s / Math.exp(W[17] * W[18]), S_MIN, fail)
  } else {
    stability = fixed(clamp(s * (1 + Math.exp(W[8]) * (11 - d) * Math.pow(s, -W[9]) * (Math.exp((1 - r) * W[10]) - 1) * (g === 2 ? W[15] : 1) * (g === 4 ? W[16] : 1)), S_MIN, S_MAX))
  }
  return { stability, difficulty: nextDifficulty(d, g) }
}

/* ---- Fuzz: the Alea generator, seeded like in the Swift package ---- */

/** How Swift prints a Double: whole numbers keep ".0". */
const swift = (x: number) => (Number.isInteger(x) ? `${x}.0` : String(x))
/** The first number of the generator for a seed. */
export function alea(seed: string): number {
  let n = 0xefc8249d
  const mash = (text: string) => {
    for (let i = 0; i < text.length; i++) {
      n += text.charCodeAt(i)
      let h = 0.02519603282416938 * n
      n = h >>> 0
      h -= n
      h *= n
      n = h >>> 0
      h -= n
      n += h * 0x100000000
    }
    return (n >>> 0) * 2.3283064365386963e-10
  }
  let s0 = mash(' ')
  const s1 = mash(' ')
  const s2 = mash(' ')
  s0 -= mash(seed)
  if (s0 < 0) s0 += 1
  void s1; void s2 // only later numbers need them
  const t = 2091639 * s0 + 2.3283064365386963e-10
  return t - Math.floor(t)
}

const RANGES = [[2.5, 7, 0.15], [7, 20, 0.1], [20, Infinity, 0.05]] as const
function interval(stability: number, modifier: number, elapsed: number, seed: string): number {
  const days = Math.min(Math.max(1, Math.round(stability * modifier)), MAX_INTERVAL)
  if (days < 2.5) return days
  let delta = 1
  for (const [from, to, factor] of RANGES) delta += factor * Math.max(Math.min(days, to) - from, 0)
  const max = Math.min(Math.round(days + delta), MAX_INTERVAL)
  let min = Math.max(2, Math.round(days - delta))
  if (days > elapsed) min = Math.max(min, elapsed + 1)
  min = Math.min(min, max)
  return Math.floor(alea(seed) * (max - min + 1) + min)
}

/** The cards every grade would give, for the labels on the buttons and for the answer itself. */
export function preview(card: Card, now: number, retention: number): Record<Grade, Card> {
  const modifier = fixed((Math.pow(retention, 1 / DECAY) - 1) / FACTOR)
  // Whole days between dates in UTC, not 24-hour spans.
  const elapsed = card.state !== 0 && card.last ? Math.floor(now / DAY) - Math.floor(card.last / DAY) : 0
  const reps = card.reps + 1
  const seed = `${swift(now / 1000)}_${reps}_${swift(card.difficulty * card.stability)}`
  const make = (g: Grade): Card | null => {
    const memory = nextMemory(card.stability, card.difficulty, elapsed, g)
    return memory && { ...card, ...memory, elapsed, reps, last: now }
  }
  const inDays = (c: Card, days: number): Card => ({ ...c, state: 2, step: 0, scheduled: days, due: now + days * DAY })
  const spread = (c: Card) => interval(c.stability, modifier, elapsed, seed)
  const inSteps = (c: Card, g: Grade, to: State): Card => {
    const steps = card.state >= 2 ? RELEARNING : LEARNING
    const second = steps[1]
    let minutes = 0
    let step = 0
    if (card.step < steps.length) {
      if (g === 1) minutes = steps[card.state === 2 ? card.step : 0]!
      else if (card.state !== 2 && g === 2) { minutes = Math.round(second === undefined ? steps[0]! * 1.5 : (steps[0]! + second) / 2); step = card.step }
      else if (card.state !== 2 && g === 3 && card.step + 1 < steps.length) { step = card.step + 1; minutes = steps[step]! }
    }
    return minutes > 0 ? { ...c, state: to, step, scheduled: 0, due: now + minutes * MINUTE } : inDays(c, spread(c))
  }
  const cap = (c: Card): Card => (c.scheduled > MAX_INTERVAL ? { ...c, scheduled: MAX_INTERVAL, due: now + MAX_INTERVAL * DAY } : c)

  const made = ([1, 2, 3, 4] as const).map(make)
  if (made.some((c) => !c)) {
    // Impossible numbers (a damaged record): ask again soon instead of failing.
    const soon = { ...card, due: now + 10 * MINUTE }
    return { 1: soon, 2: soon, 3: soon, 4: soon }
  }
  const [again, hard, good, easy] = made as [Card, Card, Card, Card]
  if (card.state !== 2) {
    const to: State = card.state === 0 ? 1 : card.state
    return { 1: cap(inSteps(again, 1, to)), 2: cap(inSteps(hard, 2, to)), 3: cap(inSteps(good, 3, to)), 4: cap(inSteps(easy, 4, to)) }
  }
  const hardDays = Math.min(spread(hard), spread(good))
  const goodDays = Math.max(spread(good), hardDays + 1)
  const easyDays = Math.max(spread(easy), goodDays + 1)
  return {
    1: cap({ ...inSteps(again, 1, 3), lapses: card.lapses + 1 }),
    2: cap(inDays(hard, hardDays)), 3: cap(inDays(good, goodDays)), 4: cap(inDays(easy, easyDays)),
  }
}
export const review = (card: Card, grade: Grade, now: number, retention: number): Card => preview(card, now, retention)[grade]

/* ---- In records a card is ten numbers ---- */
export type CardRow = [due: number, stability: number, difficulty: number, elapsed: number, scheduled: number, step: number, reps: number, lapses: number, state: number, last: number]
export const packCard = (c: Card): CardRow => [c.due, c.stability, c.difficulty, c.elapsed, c.scheduled, c.step, c.reps, c.lapses, c.state, c.last]
export const isCardRow = (x: unknown): x is CardRow => Array.isArray(x) && x.length === 10 && x.every((n) => typeof n === 'number' && Number.isFinite(n)) && [0, 1, 2, 3].includes(x[8] as number)
export const unpackCard = (r: CardRow): Card => ({ due: r[0], stability: r[1], difficulty: r[2], elapsed: r[3], scheduled: r[4], step: r[5], reps: r[6], lapses: r[7], state: r[8] as State, last: r[9] })
