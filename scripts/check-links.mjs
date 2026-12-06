#!/usr/bin/env node
// 내부 링크·이미지·CSS url() 검사 (linkinator 8.1.0 라이브러리 호출) + 도달성 검사.
// 계약: docs/spec/officevalley-site.md §3 "scripts/check-links.mjs 동작 (계약)"
//
// 사용법:
//   node scripts/check-links.mjs --site _site      # 빌드 결과 폴더 검사 (로컬·CI)
//   node scripts/check-links.mjs --base https://cakel.github.io/   # 배포본 검사
//   node scripts/check-links.mjs --self-test       # 정규화·unlinked_html 매칭 자체 검사
// 옵션:
//   --config <file>   unlinked_html을 읽을 설정 파일 (기본: _config.yml)
//
// 종료 코드: 0 통과, 1 실패 (검사 실패·사용법 오류 모두, 스펙 §3)

import fs from 'node:fs';
import net from 'node:net';
import path from 'node:path';
import {check} from 'linkinator';

const CSS_PATH = '/assets/css/main.css';
const USAGE = '사용법: node scripts/check-links.mjs --site <폴더> | --base <URL> | --self-test  [--config _config.yml]';

// ── URL 정규화 ────────────────────────────────────────────────
// ① 쿼리·프래그먼트 제거 ② \ → / ③ (base) 같은 origin이면 pathname만
// ④ ".", "./" → "/", 그 밖에는 앞에 / ⑤ /x/index.html·/x/ → /x/, 확장자 없는 마지막 구간만 /x → /x/
export function normalizeUrl(raw, baseOrigin = null) {
  let u = String(raw);
  if (baseOrigin) {
    let parsed = null;
    try {
      parsed = new URL(u);
    } catch {
      parsed = null;
    }
    if (parsed) {
      if (parsed.origin !== baseOrigin) return parsed.href; // 다른 출처는 그대로 (비교 대상 아님)
      u = parsed.pathname;
    }
  }
  u = u.replace(/[?#].*$/s, '');
  u = u.replace(/\\/g, '/');
  if (u === '.' || u === './' || u === '') {
    u = '/';
  } else if (u.startsWith('./')) {
    u = u.slice(1);
  } else if (!u.startsWith('/')) {
    u = '/' + u;
  }
  if (u === '/index.html') return '/';
  if (u.endsWith('/index.html')) return u.slice(0, -'index.html'.length);
  if (!u.endsWith('/')) {
    const last = u.slice(u.lastIndexOf('/') + 1);
    if (!last.includes('.')) u += '/';
  }
  return u;
}

// ── unlinked_html 매칭 (Ruby 검증 규칙 0·10과 같은 문법) ───────
// ① "이름*.html": 사이트 루트에 있고 이름으로 시작해 .html로 끝나는 파일 (이름 1글자 이상)
// ② "폴더/": 사이트 루트 바로 아래의 한 구간 폴더(예: admin/, a/b/는 불허). 그 폴더 아래 모든 파일 (깊이 무관)
// 비교 대상: 앞의 /를 뗀 사이트 기준 경로, 대소문자 구분
const FILE_PATTERN = /^([^/*\s]+)\*\.html$/;
const DIR_PATTERN = /^[^/*\s]+\/$/;

export function validateUnlinkedPattern(p) {
  if (typeof p !== 'string') return false;
  if (p.startsWith('/')) return false;
  return FILE_PATTERN.test(p) || DIR_PATTERN.test(p);
}

export function matchesUnlinked(relPath, patterns) {
  for (const p of patterns) {
    const fm = FILE_PATTERN.exec(p);
    if (fm) {
      if (!relPath.includes('/') && relPath.startsWith(fm[1]) && relPath.endsWith('.html')) return true;
    } else if (DIR_PATTERN.test(p)) {
      if (relPath.startsWith(p)) return true;
    }
  }
  return false;
}

// _config.yml에서 unlinked_html만 읽는다 (흐름 목록 ["a", "b"] 또는 블록 목록 "- a").
// 의존성을 늘리지 않으려고 이 키만 처리하는 최소 파서다. 읽지 못하면 오류로 멈춘다.
export function parseUnlinkedHtml(text) {
  const lines = text.replace(/^﻿/, '').split(/\r?\n/);
  const idx = lines.findIndex(l => /^unlinked_html\s*:/.test(l));
  if (idx < 0) return [];
  const rest = lines[idx].replace(/^unlinked_html\s*:/, '').replace(/\s+#.*$/, '').trim();
  const unquote = s => {
    const t = s.trim();
    if (/^"(.*)"$/s.test(t) || /^'(.*)'$/s.test(t)) return t.slice(1, -1);
    return t;
  };
  if (rest.startsWith('[')) {
    if (!rest.endsWith(']')) throw new Error('unlinked_html 목록은 한 줄 ["a", "b"] 형식이어야 합니다');
    const inner = rest.slice(1, -1).trim();
    if (inner === '') return [];
    return inner.split(',').map(unquote);
  }
  if (rest !== '' && rest !== '~' && rest !== 'null') {
    throw new Error(`unlinked_html은 목록이어야 합니다: ${rest}`);
  }
  const items = [];
  for (let i = idx + 1; i < lines.length; i++) {
    const l = lines[i];
    if (/^\s*(#.*)?$/.test(l)) continue;
    const m = /^\s*-\s+(.*?)(\s+#.*)?$/.exec(l);
    if (!m) break;
    items.push(unquote(m[1]));
  }
  return items;
}

function escapeRegex(s) {
  return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

// ── 자체 검사 ──────────────────────────────────────────────────
function selfTest() {
  const failures = [];
  const eq = (label, actual, expected) => {
    if (actual !== expected) failures.push(`${label}: 기대 ${JSON.stringify(expected)}, 실제 ${JSON.stringify(actual)}`);
  };
  // --site 결과 표기 (Windows .\ · Linux ./ · 앞에 / 없는 상대 경로)
  const siteCases = [
    ['.\\', '/'],
    ['./', '/'],
    ['.', '/'],
    ['404.html', '/404.html'],
    ['gunpo/', '/gunpo/'],
    ['gunpo\\', '/gunpo/'],
    ['.\\gunpo\\', '/gunpo/'],
    ['./gunpo/', '/gunpo/'],
    ['gunpo', '/gunpo/'],
    ['gunpo/index.html', '/gunpo/'],
    ['gunpo\\index.html', '/gunpo/'],
    ['index.html', '/'],
    ['/index.html', '/'],
    ['assets/css/main.css', '/assets/css/main.css'],
    ['assets\\css\\main.css', '/assets/css/main.css'],
    ['.\\assets\\css\\main.css', '/assets/css/main.css'],
    ['gunpo/?frm=a#top', '/gunpo/'],
    ['/x', '/x/'],
    ['/a.b/c', '/a.b/c/'],
    ['admin/index.html', '/admin/'],
    ['google123.html', '/google123.html'],
  ];
  for (const [inp, exp] of siteCases) eq(`정규화(site) ${inp}`, normalizeUrl(inp), exp);
  // --base 결과 표기 (절대 URL)
  const origin = 'https://cakel.github.io';
  const baseCases = [
    ['https://cakel.github.io/', '/'],
    ['https://cakel.github.io', '/'],
    ['https://cakel.github.io/index.html', '/'],
    ['https://cakel.github.io/gunpo/', '/gunpo/'],
    ['https://cakel.github.io/gunpo', '/gunpo/'],
    ['https://cakel.github.io/gunpo/index.html?x=1#y', '/gunpo/'],
    ['https://cakel.github.io/404.html', '/404.html'],
    ['https://cakel.github.io/assets/css/main.css', '/assets/css/main.css'],
    ['https://example.com/a', 'https://example.com/a'],
  ];
  for (const [inp, exp] of baseCases) eq(`정규화(base) ${inp}`, normalizeUrl(inp, origin), exp);
  // unlinked_html 테스트 벡터 (스펙 §5, Ruby와 공통)
  const patterns = ['google*.html', 'naver*.html', 'admin/'];
  const vectors = [
    ['google123.html', true],
    ['Google123.html', false],
    ['sub/google1.html', false],
    ['admin/index.html', true],
    ['admin/a/b.html', true],
    ['admin-x.html', false],
    ['administrator/x.html', false],
  ];
  for (const [p, exp] of vectors) eq(`unlinked_html ${p}`, matchesUnlinked(p, patterns), exp);
  // 패턴 문법
  const patternCases = [
    ['google*.html', true],
    ['admin/', true],
    ['a/b/', false],
    ['*.html', false],
    ['/admin/', false],
    ['admin', false],
    ['google*.htm', false],
    ['go*gle*.html', false],
  ];
  for (const [p, exp] of patternCases) eq(`패턴 문법 ${p}`, validateUnlinkedPattern(p), exp);
  // 설정 파서
  eq('설정 파서(흐름)', JSON.stringify(parseUnlinkedHtml('a: 1\nunlinked_html: ["google*.html", \'admin/\']   # 주석\n')), JSON.stringify(['google*.html', 'admin/']));
  eq('설정 파서(블록)', JSON.stringify(parseUnlinkedHtml('unlinked_html:\n  - google*.html\n  - "admin/"\nnext: 1\n')), JSON.stringify(['google*.html', 'admin/']));
  eq('설정 파서(없음)', JSON.stringify(parseUnlinkedHtml('title: x\n')), '[]');
  // 건너뛰기 정규식 (--base): 같은 호스트는 검사, 접두어만 같은 다른 호스트는 건너뜀
  const skip = new RegExp(`^https?://(?!${escapeRegex('cakel.github.io')}(?:[/:]|$))`);
  eq('건너뛰기(base) 같은 호스트', skip.test('https://cakel.github.io/gunpo/'), false);
  eq('건너뛰기(base) 호스트만', skip.test('https://cakel.github.io'), false);
  eq('건너뛰기(base) 다른 호스트', skip.test('https://cakel.github.io.evil.test/'), true);
  eq('건너뛰기(base) 외부', skip.test('https://talk.naver.com/ct/x'), true);
  const siteSkip = new RegExp('^https?://(?!127\\.0\\.0\\.1|localhost)');
  eq('건너뛰기(site) 로컬', siteSkip.test('http://localhost:5000/a'), false);
  eq('건너뛰기(site) 외부', siteSkip.test('https://cakel.github.io/'), true);
  // 요약 줄 분류용 url: 읽기
  eq('설정 url 호스트', siteHostFromConfig('title: x\nurl: https://cakel.github.io   # 주석\nbaseurl: ""\n'), 'cakel.github.io');
  eq('설정 url 호스트(따옴표)', siteHostFromConfig('url: "https://example.com:4000"\n'), 'example.com:4000');
  eq('설정 url 호스트(없음)', siteHostFromConfig('baseurl: ""\n'), null);

  if (failures.length) {
    console.error(`자체 검사 실패 ${failures.length}건:`);
    for (const f of failures) console.error(`  - ${f}`);
    return 1;
  }
  console.log('자체 검사 통과 (URL 정규화, unlinked_html 매칭, 설정 파서, 건너뛰기 정규식, 설정 url 호스트)');
  return 0;
}

// ── 공통 판정 ──────────────────────────────────────────────────
function listHtmlFiles(dir) {
  const out = [];
  const walk = sub => {
    for (const ent of fs.readdirSync(path.join(dir, sub), {withFileTypes: true})) {
      const rel = sub ? `${sub}/${ent.name}` : ent.name;
      if (ent.isDirectory()) walk(rel);
      else if (ent.isFile() && rel.endsWith('.html')) out.push(rel);
    }
  };
  walk('');
  return out.sort();
}

// 설정 파일의 최상위 url: 값에서 호스트를 꺼낸다(요약 줄 분류용, 실패해도 검사에는 영향 없음)
function siteHostFromConfig(text) {
  const m = /^url:[ \t]*["']?([^"'#\s]+)/m.exec(text);
  if (!m) return null;
  try {
    return new URL(m[1]).host;
  } catch {
    return null;
  }
}

function hostOf(u) {
  try {
    return new URL(u).host;
  } catch {
    return null;
  }
}

function report({links, expected, baseOrigin, siteHost}) {
  const errors = [];
  const norm = u => normalizeUrl(u, baseOrigin);

  // 1. 깨진 링크 0개
  const broken = links.filter(l => l.state === 'BROKEN');
  for (const l of broken) {
    const shown = norm(l.url);
    errors.push(`깨진 링크: ${shown}${shown === l.url ? '' : ` (원래 표기 ${l.url})`} (상태 ${l.status ?? '없음'}, 위치: ${l.parent ? norm(l.parent) : '시작 경로'})`);
  }

  // 2. 도달성
  const ok = new Set(links.filter(l => l.state === 'OK').map(l => norm(l.url)));
  for (const page of expected) {
    if (!ok.has(page)) errors.push(`도달하지 못한 페이지: ${page} (어디서도 링크되지 않았거나 검사에서 빠짐)`);
  }

  // 3. CSS 검사 증명
  const cssChecked = links.filter(l => l.state === 'OK' && l.parent && norm(l.parent) === CSS_PATH);
  if (cssChecked.length === 0) {
    errors.push(`CSS 검사 증명 실패: ${CSS_PATH} 안의 url() 자원이 하나도 검사되지 않았습니다 (checkCss가 꺼졌거나 CSS 전용 자원이 없음)`);
  }

  const okCount = links.filter(l => l.state === 'OK').length;
  // 건너뛴 링크는 모두 절대 URL. --site 모드에선 사이트 자기 주소(jekyll-seo-tag의 canonical·og:url 등)도 여기에 들어가므로 따로 센다.
  const skippedLinks = links.filter(l => l.state === 'SKIPPED');
  const sameHost = skippedLinks.filter(l => siteHost && hostOf(l.url) === siteHost).length;
  const skipped = `${skippedLinks.length}개 (사이트 자기 주소 ${sameHost}개, 다른 호스트 ${skippedLinks.length - sameHost}개)`;
  console.log(`검사 결과: 정상 ${okCount}개, 깨짐 ${broken.length}개, 건너뜀(절대 URL) ${skipped}, 도달 확인 대상 ${expected.length}쪽, CSS 안 자원 ${cssChecked.length}개`);
  if (errors.length) {
    console.error(`링크 검사 실패 ${errors.length}건:`);
    for (const e of errors) console.error(`  - ${e}`);
    return 1;
  }
  console.log('링크 검사 통과');
  return 0;
}

// 시작 경로마다 check()를 따로, 차례로 부르고 결과를 합친다.
// linkinator는 시작 경로마다 rootPath를 그 URL로 잡고 rootPath로 시작하는 URL만 재귀하며,
// 한 번의 호출 안에서는 같은 URL을 한 번만 검사한다(캐시 공유). 그래서 ['.', '404.html']을
// 한 번에 주면 404.html 쪽이 main.css를 먼저 발견한 실행에서는 main.css가 crawl:false로
// 캐시되어 그 안의 url() 자원이 검사되지 않는다(T2 실측: 150회 중 15회 실패, 비결정적).
// 따로 부르면 '.'(루트) 호출이 항상 사이트 전체를 재귀하므로 결과가 시작 순서에 좌우되지 않는다.
async function checkEach(paths, options, {localServer = false} = {}) {
  const links = [];
  for (const p of paths) {
    const extra = localServer ? {port: await safePort()} : {};
    const result = await check({...options, ...extra, path: p});
    links.push(...result.links);
  }
  return links;
}

// linkinator --site 서버 포트를 직접 고른다. 포트를 주지 않으면 OS가 임의 포트를 주는데,
// Node의 fetch(undici)는 WHATWG "bad port" 목록의 포트 접속을 막는다("fetch failed: bad port").
// 이 PC의 동적 포트 범위(1024~14999)에는 그런 포트(5060, 6000, 6665~6669, 10080 등)가 들어 있어
// 시작 경로가 상태 0으로 깨지는 일이 가끔 생겼다(T2 실측: 1500회 중 5~6회). 목록의 포트는 피한다.
const FETCH_BAD_PORTS = new Set([
  0, 1, 7, 9, 11, 13, 15, 17, 19, 20, 21, 22, 23, 25, 37, 42, 43, 53, 69, 77, 79, 87, 95, 101, 102, 103,
  104, 109, 110, 111, 113, 115, 117, 119, 123, 135, 137, 139, 143, 161, 179, 389, 427, 465, 512, 513, 514,
  515, 526, 530, 531, 532, 540, 548, 554, 556, 563, 587, 601, 636, 989, 990, 993, 995, 1719, 1720, 1723,
  2049, 3659, 4045, 4190, 5060, 5061, 6000, 6566, 6665, 6666, 6667, 6668, 6669, 6679, 6697, 10080,
]);

function probePort() {
  return new Promise((resolve, reject) => {
    const srv = net.createServer();
    srv.once('error', reject);
    srv.listen(0, '127.0.0.1', () => {
      const {port} = srv.address();
      srv.close(() => resolve(port));
    });
  });
}

async function safePort() {
  for (let i = 0; i < 50; i++) {
    const port = await probePort();
    if (!FETCH_BAD_PORTS.has(port)) return port;
  }
  throw new Error('fetch가 허용하는 빈 포트를 찾지 못했습니다');
}

async function runSite(dir, configFile) {
  if (!fs.existsSync(dir) || !fs.statSync(dir).isDirectory()) {
    console.error(`사이트 폴더가 없습니다: ${dir} (먼저 JEKYLL_ENV=production bundle exec jekyll build)`);
    return 1;
  }
  if (!fs.existsSync(configFile)) {
    console.error(`설정 파일이 없습니다: ${configFile}`);
    return 1;
  }
  let patterns;
  let siteHost;
  try {
    const configText = fs.readFileSync(configFile, 'utf8');
    patterns = parseUnlinkedHtml(configText);
    siteHost = siteHostFromConfig(configText);
  } catch (e) {
    console.error(`${configFile}의 unlinked_html을 읽지 못했습니다: ${e.message}`);
    return 1;
  }
  const bad = patterns.filter(p => !validateUnlinkedPattern(p));
  if (bad.length) {
    console.error(`unlinked_html 항목 형식 오류(허용: "이름*.html" 또는 "폴더/"): ${bad.join(', ')}`);
    return 1;
  }
  const htmlFiles = listHtmlFiles(dir).filter(f => !matchesUnlinked(f, patterns));
  const expected = [...new Set(htmlFiles.map(f => normalizeUrl(f)))];
  if (!expected.includes('/') || !expected.includes('/404.html')) {
    console.error(`${dir}에 index.html 또는 404.html이 없습니다`);
    return 1;
  }
  const links = await checkEach(['.', '404.html'], {
    serverRoot: dir,
    recurse: true,
    checkCss: true,
    linksToSkip: ['^https?://(?!127\\.0\\.0\\.1|localhost)'],
  }, {localServer: true});
  return report({links, expected, baseOrigin: null, siteHost});
}

async function runBase(rawBase) {
  let base;
  try {
    base = new URL(rawBase.endsWith('/') ? rawBase : rawBase + '/');
  } catch {
    console.error(`올바른 URL이 아닙니다: ${rawBase}`);
    return 1;
  }
  const baseStr = base.href;
  const origin = base.origin;

  // sitemap.xml: HTTP 200, <loc> 1개 이상
  const sitemapUrl = new URL('sitemap.xml', baseStr).href;
  let locs = [];
  try {
    const res = await fetch(sitemapUrl, {redirect: 'follow'});
    if (res.status !== 200) {
      console.error(`sitemap.xml 응답이 200이 아닙니다: ${res.status} (${sitemapUrl})`);
      return 1;
    }
    const xml = await res.text();
    locs = [...xml.matchAll(/<loc>\s*([^<]+?)\s*<\/loc>/g)].map(m => m[1].replace(/&amp;/g, '&'));
  } catch (e) {
    console.error(`sitemap.xml을 가져오지 못했습니다: ${e.message}`);
    return 1;
  }
  if (locs.length === 0) {
    console.error(`sitemap.xml에 <loc>가 없습니다 (${sitemapUrl})`);
    return 1;
  }
  const expected = [...new Set([...locs.map(u => normalizeUrl(u, origin)), '/404.html'])];

  const links = await checkEach([baseStr, new URL('404.html', baseStr).href], {
    recurse: true,
    checkCss: true,
    linksToSkip: [`^https?://(?!${escapeRegex(base.host)}(?:[/:]|$))`],
  });
  return report({links, expected, baseOrigin: origin, siteHost: base.host});
}

async function main(argv) {
  const args = {config: '_config.yml'};
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--self-test') args.selfTest = true;
    else if (a === '--site' || a === '--base' || a === '--config') {
      const v = argv[++i];
      if (v === undefined || v === '' || v.startsWith('--')) {
        console.error(`${a} 뒤에 값이 없습니다`);
        console.error(USAGE);
        return 1;
      }
      args[a.slice(2)] = v;
    } else {
      console.error(`알 수 없는 옵션: ${a}`);
      console.error(USAGE);
      return 1;
    }
  }
  if (args.selfTest) return selfTest();
  // 실제 검사 전에도 자체 검사를 돌려, 정규화가 깨진 상태로 녹색이 나오지 않게 한다
  if (selfTest() !== 0) return 1;
  if (args.site && !args.base) return runSite(args.site, args.config);
  if (args.base && !args.site) return runBase(args.base);
  console.error(USAGE);
  return 1;
}

// process.exit()를 쓰지 않는다: Windows에서 HTTP 핸들이 닫히는 중에 강제 종료하면
// libuv 단언 실패(UV_HANDLE_CLOSING)로 종료 코드가 127로 바뀐다(T1 실측). exitCode만 정하고 자연 종료한다.
main(process.argv.slice(2)).then(
  code => {
    process.exitCode = code;
  },
  err => {
    console.error(`검사 중 오류: ${err?.stack ?? err}`);
    process.exitCode = 1;
  },
);
