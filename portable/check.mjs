// Checks a running SpecForge, with Node.js alone: node check.mjs <base url> <folder for the downloads>
import { mkdirSync, writeFileSync } from 'node:fs'
const [base, outDir] = process.argv.slice(2)
mkdirSync(outDir, { recursive: true })
const ok = (cond, what) => { if (!cond) { console.error('FAILED: ' + what); process.exit(1) } console.log('  ok: ' + what) }
const get = async (path) => { const r = await fetch(base + path); ok(r.ok, `${path} answers (${r.status})`); return r }

for (const page of ['/', '/projects', '/capability-map', '/reports', '/guide/specforge']) {
  ok((await (await get(page)).text()).includes('<div id="root">'), `page ${page} is the app`)
}
const projects = await (await get('/api/projects')).json()
const sample = projects.find((p) => p.name === 'Order Service')
ok(sample, 'the Order Service sample is there')
const p = `/api/projects/${sample.id}`
const specs = await (await get(`${p}/specs`)).json()
ok(JSON.stringify(specs).includes('openapi'), 'the OpenAPI spec is generated')
const code = Buffer.from(await (await get(`${p}/generate/code.zip`)).arrayBuffer())
ok(code.length > 10000 && code[0] === 0x50 && code[1] === 0x4b, `generated code is a zip (${code.length} bytes)`)
writeFileSync(`${outDir}/code.zip`, code)
const diagrams = await (await get(`${p}/diagrams`)).json()
const first = (diagrams.diagrams ?? diagrams)[0]
ok(first, 'diagrams are listed')
const png = Buffer.from(await (await get(`${p}/diagrams/${first.id}.png?download=false`)).arrayBuffer())
ok(png.length > 1000 && png.subarray(1, 4).toString() === 'PNG', `a PlantUML diagram draws as PNG (${png.length} bytes)`)
writeFileSync(`${outDir}/diagram.png`, png)
const svg = await (await get(`${p}/diagrams/${first.id}.svg?download=false`)).text()
ok(svg.includes('<svg') && /<text[^>]*>[^<]+</.test(svg), 'a PlantUML diagram draws as SVG, with text')
const library = await (await get('/api/library')).json()
ok(library.objects > 0 && library.fields > 0, `the shared library is made (${library.objects} objects, ${library.fields} fields)`)
const report = await (await get('/api/reports/projects')).json()
ok(report.totals.projects >= 1, 'reports answer')
console.log('  all checks passed')
