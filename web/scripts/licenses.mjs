// Collects the licences of the libraries that end up in the built app → web/public/licenses.txt
import { existsSync, readFileSync, writeFileSync } from 'node:fs'
const root = new URL('../node_modules/', import.meta.url)
const PACKAGES = ['react', 'react-dom', 'scheduler', 'workbox-window', 'workbox-core', 'workbox-precaching', 'workbox-routing', 'workbox-strategies']
const line = '='.repeat(72)
const out = ['Latent uses the following libraries. The code of Latent is under the MIT licence, its learning content under CC BY 4.0.\n']
for (const name of PACKAGES) {
  const at = (f) => new URL(`${name}/${f}`, root)
  if (!existsSync(at('package.json'))) throw new Error(`not installed: ${name}`)
  const p = JSON.parse(readFileSync(at('package.json'), 'utf8'))
  const file = ['LICENSE', 'LICENSE.md', 'LICENSE.txt', 'license'].map(at).find((f) => existsSync(f))
  out.push(`${line}\n${p.name} ${p.version}\nLicence: ${p.license}\nSource: https://www.npmjs.com/package/${p.name}\n`)
  if (file) out.push(readFileSync(file, 'utf8').trim() + '\n')
}
// src/srs/fsrs.ts repeats its calculations, so that the phone and the Mac give the same dates.
out.push(`${line}\nswift-fsrs 6.0.0 (its calculations, rewritten in TypeScript)\nLicence: MIT\nSource: https://github.com/open-spaced-repetition/swift-fsrs\n\n${readFileSync(process.argv[2], 'utf8').trim()}\n`)
writeFileSync(new URL('../public/licenses.txt', import.meta.url), out.join('\n'))
