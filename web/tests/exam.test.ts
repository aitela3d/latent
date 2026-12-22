import { readFileSync } from 'node:fs'
import { describe, expect, it } from 'vitest'
import { Content, title, type Core } from '../src/content'
import { Exam, buildExam, correctOf, examScopes, examSize, termOf } from '../src/study/exam'

const content = new Content(JSON.parse(readFileSync(new URL('../generated/core.json', import.meta.url), 'utf8')) as Core)
const seeded = (n: number) => () => (n = (n * 16807) % 2147483647) / 2147483647

describe('exams', () => {
  it('every topic and large section makes a full exam in both languages', () => {
    let kinds = new Set<string>()
    for (const cat of content.categories) for (const scope of examScopes(content, cat)) for (const lang of ['ru', 'en'] as const) for (const difficulty of ['normal', 'hard'] as const) {
      const size = examSize(content, scope, difficulty)
      const qs = buildExam(scope, difficulty, content, lang, seeded(size + 11))
      expect(qs.length).toBe(size)
      expect(size).toBeLessThanOrEqual(scope.includes('/') ? 10 : 20)
      expect(new Set(qs.map(termOf)).size).toBe(size)
      for (const q of qs) {
        const term = content.terms.get(termOf(q))!
        expect(`${term.cat}/${term.sub}`.startsWith(scope)).toBe(true)
        if (difficulty === 'normal') expect(term.level).toBeLessThan(3)
        if (q.t === 'choice') { expect(q.q.options[correctOf(q)]!.term).toBe(term.id); kinds = kinds.add(q.q.kind) } else { expect(q.name).toBe(title(term)); kinds = kinds.add(`truth ${q.isTrue}`) }
      }
    }
    expect([...kinds].sort()).toEqual(['expansion', 'gistToTerm', 'termToGist', 'truth false', 'truth true'])
  })
  it('counts, saves once, unanswered is wrong', () => {
    const qs = buildExam('comfyui', 'normal', content, 'ru', seeded(5))
    let saved = 0
    const all = new Exam('comfyui', 'normal', qs, false, () => { saved++ })
    for (const q of qs) all.answer(correctOf(q))
    all.answer(0); all.finish()
    expect([all.over, all.score, all.part, all.wrong.length, saved]).toEqual([true, 20, 1, 0, 1])
    const some = new Exam('comfyui', 'normal', qs, true, () => { saved++ }, () => {}, 1000)
    some.answer(correctOf(qs[0]!)); some.answer(correctOf(qs[1]!) === 0 ? 1 : 0); some.finish()
    expect([some.score, some.wrong.length, some.wrong.at(-1)!.answer, some.endsAt, saved]).toEqual([1, 19, null, 801_000, 2])
  })
})
