// Checks a running SpecForge, with Node.js alone:
//   node check.mjs <base url> <folder for the downloads> <the first admin's password file (data/initial-admin-password.txt)>
// It signs in as the first admin, as a browser does (session and XSRF-TOKEN cookies, the token echoed on changes).
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
const [base, outDir, passwordFile] = process.argv.slice(2)
mkdirSync(outDir, { recursive: true })
const ok = (cond, what) => { if (!cond) { console.error('FAILED: ' + what); process.exit(1) } console.log('  ok: ' + what) }
const cookies = new Map()
const send = async (path, init = {}) => {
  const headers = { ...(init.headers ?? {}), Cookie: [...cookies].map(([k, v]) => `${k}=${v}`).join('; ') }
  if (init.method && init.method !== 'GET' && cookies.has('XSRF-TOKEN')) headers['X-XSRF-TOKEN'] = decodeURIComponent(cookies.get('XSRF-TOKEN'))
  const r = await fetch(base + path, { ...init, headers, redirect: 'manual' })
  for (const c of r.headers.getSetCookie()) { const [kv] = c.split(';'); const i = kv.indexOf('='); cookies.set(kv.slice(0, i), kv.slice(i + 1)) }
  return r
}
const get = async (path) => { const r = await send(path); ok(r.ok, `${path} answers (${r.status})`); return r }

for (const page of ['/', '/projects', '/capability-map', '/reports', '/guide/specforge', '/changes', '/admin']) {
  ok((await (await get(page)).text()).includes('<div id="root">'), `page ${page} is the app`)
}

// Sign-in is on: nobody signed in is refused; the first admin signs in.
ok((await send('/api/projects')).status === 401, 'the API refuses anyone not signed in')
const methods = await (await get('/api/auth/methods')).json()
ok(methods.some((m) => m.source === 'BUILTIN'), 'SpecForge accounts are offered')
const password = readFileSync(passwordFile, 'utf8').match(/password (\S+)/)[1]
const login = await send('/api/auth/login', { method: 'POST', headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ username: 'admin', password, source: 'BUILTIN' }) })
ok(login.ok && (await login.json()).user.roles.includes('Admin'), `the first admin signs in (${login.status})`)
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
const users = await (await get('/api/admin/users')).json()
ok(users.some((u) => u.username === 'admin'), 'administration answers')
const database = await (await get(`${p}/database`)).json()
ok(database.dialects.length === 4, 'the database design answers')
console.log('  all checks passed')
