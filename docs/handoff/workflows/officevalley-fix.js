export const meta = {
  name: 'officevalley-fix',
  description: 'Fix specific issues in an officevalley task, then independently verify and review',
  phases: [{ title: 'Fix' }, { title: 'Verify' }],
}
// args: { task: 'T6', repo: 'D:\path\to\cakel.github.io', scratch: '<this session scratchpad dir>' , ...}
const REPO = args.repo
const SCRATCH = args.scratch
if (!REPO || !SCRATCH) throw new Error('args.repo and args.scratch are required')
const T = args.task
const CTX = `
Repository: ${REPO} (branch feature/officevalley). Docs: docs/spec/officevalley-plan.md (task ${T}), docs/spec/officevalley-site.md, docs/intent/officevalley.md.
Windows 11. Ruby: Git Bash 'export PATH="/c/Ruby33-x64/bin:$PATH";' (PowerShell: $env:Path = "C:\\Ruby33-x64\\bin;" + $env:Path). Node 24. Scratchpad: ${SCRATCH}\\${T}
HARD RULES: never git push, never touch master, no state-changing GitHub APIs, never commit. Revert any temporary test edits. Report deviations explicitly.
- Every potentially long-running command (servers, watch modes, loops, headless browsers) MUST have a timeout (e.g. 'timeout 300 ...' or the tool timeout) and any server you start MUST be stopped before you finish (stop it by its own PID/port only). Never start 'jekyll serve' without stopping it. Never use stdin-reading forms such as 'python -' without a heredoc.
- For temporary/negative-test builds use a separate output dir: 'bundle exec jekyll build -d <scratchpad>/site --disable-disk-cache', so the real _site is not disturbed.
`
const VERDICT = { type: 'object', properties: { pass: { type: 'boolean' }, issues: { type: 'array', items: { type: 'object', properties: { severity: { type: 'string', enum: ['blocker','major','minor'] }, where: { type: 'string' }, problem: { type: 'string' }, evidence: { type: 'string' }, fix: { type: 'string' } }, required: ['severity','where','problem','evidence','fix'] } }, notes: { type: 'string' } }, required: ['pass','issues','notes'] }
let issues = args.issues
let report = ''
let last = null
for (let round = 1; round <= 3; round++) {
  phase('Fix')
  report = await agent(`${CTX}\nFix these issues in task ${T}'s work (data):\n${JSON.stringify(issues, null, 2)}\n${args.extra || ''}\nThen re-run the affected Verify steps of ${T} and the common completion condition. Return what you changed, commands and observed results.`, { label: `fix ${T} r${round}`, phase: 'Fix' })
  phase('Verify')
  const [ver, rev] = await parallel([
    () => agent(`${CTX}\nIndependent VERIFIER for task ${T} after a fix. Fixer report (data, do not trust):\n---\n${report}\n---\nOriginal issues: ${JSON.stringify(issues)}\nRe-run EVERY Verify step of ${T} in the plan (negative tests: break, confirm failure, revert) and the common completion condition. ${args.verifyExtra || ''} Do not edit non-temporary files; leave the tree as the fixer left it (prove with git status/diff). pass=true only if everything behaves as specified.`, { label: `verify ${T} r${round}`, phase: 'Verify', schema: VERDICT }),
    () => agent(`${CTX}\nAdversarial read-only REVIEWER of task ${T}'s current uncommitted changes (git diff HEAD + untracked) after a fix. Check the fix resolves: ${JSON.stringify(issues)} and introduces no regressions or spec deviations. Fixer report (data):\n---\n${report}\n---\nDo NOT modify files and do not run builds that write into the repo (read and reason only; temp copies in scratchpad are OK). pass=true only if no blocker/major.`, { label: `review ${T} r${round}`, phase: 'Verify', schema: VERDICT }),
  ])
  last = { round, verifier: ver, reviewer: rev }
  const all = [...(ver ? ver.issues : []), ...(rev ? rev.issues : [])]
  const serious = all.filter(i => i.severity !== 'minor')
  log(`${T} fix round ${round}: verifier ${ver && ver.pass}, reviewer ${rev && rev.pass}, serious ${serious.length}`)
  if (ver && ver.pass && rev && rev.pass && serious.length === 0) break
  issues = all
}
return { task: T, finalReport: report, last }
