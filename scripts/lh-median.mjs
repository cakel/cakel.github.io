#!/usr/bin/env node
// Lighthouse JSON → 페이지·카테고리별 점수 중앙값, 실행 환경, 진단 목록 (스펙 §8 "Lighthouse 판정")
//
// 사용:
//   node scripts/lh-median.mjs --local <lh-*.json ...>   # 로컬 기록용(T9). 합격·불합격을 정하지 않음, 종료 코드 0
//   node scripts/lh-median.mjs --prod  <lh-*.json ...>   # 배포본 판정(CP4). 성공 기준 4 미달이면 종료 코드 1
//
// - 페이지는 JSON의 requestedUrl 경로로 묶는다(파일 이름에 의존하지 않음).
// - 점수는 0~100 정수로 표시한다. 카테고리 점수가 null(실행 오류)이면 "오류"로 표시하고 --prod에서는 실패.
// - 진단: 페이지마다 성능 점수가 중앙값인 실행 1회를 골라 typeof score === "number" && score < 1 인 감사를 출력
//   (score: null인 정보성 감사 제외). unsized-images는 details.items[].node.selector도 출력.
// - --local: canonical, document-latency-insight, cache-insight는 "로컬 제외", render-blocking-insight는 "정보"로 표시.
// - --prod: 성공 기준 4(성능 ≥ 90, 접근성 ≥ 95, SEO ≥ 95, 권장사항 ≥ 90, 중앙값)와
//   unsized-images 대상 중 .prose 밖(템플릿 이미지) 0건을 판정. 페이지 "/"와 "/gunpo/"가 각각 3회 있어야 한다.
//   본문 이미지인지 템플릿 이미지인지는 node.selector에 ".prose"가 있는지로 정하지 않는다. Lighthouse 13.7.0의
//   getNodeSelector(core/lib/page-functions.js)는 마지막 4단계만 남기고, 클래스는 첫 번째 것만 쓰며, id가 있으면
//   클래스 대신 id를 쓴다. 그래서 div.prose에서 4단계 이상 깊은 본문 이미지(느슨한 목록 "ul > li > p > img",
//   표 칸 "table > tbody > tr > td > img" 등)는 selector에 ".prose"가 없다(T9 검토 실측).
//   대신 classifyImage()로 판정한다. 본문은 순수 Markdown이라(검증 규칙 9: HTML·"{:" 금지) 본문 <img>에는
//   class가 붙지 않고, 템플릿 <img>에는 모두 class가 있다(hero__bg, branch-card__img, gallery__img, talktalk-float__icon).
//   1) node.snippet(요소 자신의 여는 태그)이 있으면 class 속성이 있는지로 판정
//   2) 없으면 selector 마지막 부분으로 판정: img.<템플릿 클래스> → 템플릿, 클래스 없는 "img" 또는 ".prose" 포함 → 본문,
//      그 밖(다른 클래스·id 등) → "확인 필요"로 실패(모르는 경우를 합격으로 넘기지 않음)
// - Windows Node 24에서 process.exit()가 비정상 종료한 적이 있어(T1 실측) process.exitCode만 쓴다.

import fs from 'node:fs';

const CATEGORIES = [
  ['performance', '성능', 90],
  ['accessibility', '접근성', 95],
  ['seo', 'SEO', 95],
  ['best-practices', '권장사항', 90],
];
const LOCAL_EXCLUDED = new Set(['canonical', 'document-latency-insight', 'cache-insight']);
const INFO_ONLY = new Set(['render-blocking-insight']);
const PROD_PAGES = ['/', '/gunpo/'];
const TEMPLATE_IMG_CLASSES = ['hero__bg', 'branch-card__img', 'gallery__img', 'talktalk-float__icon'];
const RUNS_PER_PAGE = 3;

function usage(msg) {
  if (msg) console.error(`오류: ${msg}`);
  console.error('사용법: node scripts/lh-median.mjs (--local | --prod) <lh-*.json ...>');
  process.exitCode = 1;
}

function median(sorted) {
  // 홀수 개면 가운데, 짝수 개면 가운데 두 값의 평균
  const n = sorted.length;
  if (n === 0) return null;
  return n % 2 ? sorted[(n - 1) / 2] : (sorted[n / 2 - 1] + sorted[n / 2]) / 2;
}

function pct(score) {
  return typeof score === 'number' ? Math.round(score * 100) : null;
}

function pagePath(lhr) {
  const u = lhr.requestedUrl || lhr.finalDisplayedUrl || lhr.finalUrl || '';
  try {
    return new URL(u).pathname;
  } catch {
    return u || '(알 수 없음)';
  }
}

// unsized-images 항목 → 'body'(본문 이미지, 판정 제외) | 'template'(템플릿 이미지, 실패) | 'unknown'(확인 필요, 실패)
function classifyImage(item) {
  const snippet = String(item.node?.snippet || '').trim();
  if (/^<img\b/i.test(snippet)) {
    const tag = snippet.match(/^<img\b[^>]*>/i)?.[0] || snippet;
    return /\sclass\s*=/i.test(tag) ? 'template' : 'body';
  }
  const sel = String(item.node?.selector || '').trim();
  const last = sel.split('>').pop().trim();
  const cls = last.match(/^img\.([\w-]+)$/)?.[1];
  if (cls && TEMPLATE_IMG_CLASSES.includes(cls)) return 'template';
  if (last === 'img' || /\.prose(?![\w-])/.test(sel)) return 'body';
  return 'unknown';
}

function main(argv) {
  const modes = argv.filter((a) => a === '--local' || a === '--prod');
  const files = argv.filter((a) => !a.startsWith('--'));
  const unknown = argv.filter((a) => a.startsWith('--') && a !== '--local' && a !== '--prod');
  if (unknown.length) return usage(`알 수 없는 옵션: ${unknown.join(' ')}`);
  if (modes.length !== 1) return usage('--local 또는 --prod 중 하나를 정확히 지정하세요');
  if (files.length === 0) return usage('Lighthouse JSON 파일을 1개 이상 주세요');
  const mode = modes[0];

  // 1. 읽기
  const runs = [];
  for (const f of files) {
    let lhr;
    try {
      lhr = JSON.parse(fs.readFileSync(f, 'utf8'));
    } catch (e) {
      return usage(`${f}를 JSON으로 읽지 못했습니다: ${e.message}`);
    }
    if (!lhr || !lhr.categories || !lhr.audits) return usage(`${f}는 Lighthouse 결과(JSON)가 아닙니다`);
    runs.push({ file: f, lhr, page: pagePath(lhr) });
  }

  // 2. 페이지별로 묶기 (입력 순서 유지)
  const pages = new Map();
  for (const r of runs) {
    if (!pages.has(r.page)) pages.set(r.page, []);
    pages.get(r.page).push(r);
  }

  const failures = [];

  // 3. 실행 환경 표
  console.log('## 실행 환경\n');
  console.log('| 파일 | 페이지 | Lighthouse | Chrome | formFactor | throttlingMethod | 실행 오류 |');
  console.log('|---|---|---|---|---|---|---|');
  for (const r of runs) {
    const l = r.lhr;
    const chrome = (l.environment?.hostUserAgent || l.userAgent || '').match(/(?:Headless)?Chrome\/[\d.]+/)?.[0] || '?';
    const name = r.file.replace(/^.*[\\/]/, '');
    console.log(`| ${name} | ${r.page} | ${l.lighthouseVersion || '?'} | ${chrome} | ${l.configSettings?.formFactor || '?'} | ${l.configSettings?.throttlingMethod || '?'} | ${l.runtimeError ? l.runtimeError.code : '-'} |`);
  }

  // 4. 점수 표 (중앙값)
  console.log('\n## 카테고리 점수 중앙값\n');
  console.log(`| 페이지 | 실행 수 | ${CATEGORIES.map(([, ko]) => ko).join(' | ')} |`);
  console.log(`|---|---|${CATEGORIES.map(() => '---').join('|')}|`);
  for (const [page, list] of pages) {
    const cells = CATEGORIES.map(([id, ko, min]) => {
      const scores = list.map((r) => pct(r.lhr.categories[id]?.score));
      const each = scores.map((s) => (s === null ? '오류' : s)).join('/');
      if (scores.some((s) => s === null)) {
        failures.push(`${page} ${ko}: 점수가 없는 실행이 있습니다(${each})`);
        return `오류 (${each})`;
      }
      const m = median([...scores].sort((a, b) => a - b));
      if (m < min) failures.push(`${page} ${ko} 중앙값 ${m} < 기준 ${min}`);
      return `${m} (${each})`;
    });
    console.log(`| ${page} | ${list.length} | ${cells.join(' | ')} |`);
  }
  console.log(`\n기준(성공 기준 4, 배포본 판정용): ${CATEGORIES.map(([, ko, min]) => `${ko} ≥ ${min}`).join(', ')}`);

  // 5. 진단: 성능 점수가 중앙값인 실행 1회
  console.log('\n## 진단 (페이지마다 성능 점수가 중앙값인 실행)\n');
  for (const [page, list] of pages) {
    const sorted = [...list].sort((a, b) => (pct(a.lhr.categories.performance?.score) ?? -1) - (pct(b.lhr.categories.performance?.score) ?? -1));
    const pick = sorted[Math.floor((sorted.length - 1) / 2)];
    const name = pick.file.replace(/^.*[\\/]/, '');
    console.log(`### ${page} — ${name} (성능 ${pct(pick.lhr.categories.performance?.score) ?? '오류'})\n`);
    const audits = Object.values(pick.lhr.audits)
      .filter((a) => typeof a.score === 'number' && a.score < 1)
      .sort((a, b) => a.score - b.score || a.id.localeCompare(b.id));
    if (audits.length === 0) {
      console.log('점수 1 미만인 감사 없음\n');
    } else {
      console.log('| 감사 ID | 제목 | 점수 | 표시값 | 비고 |');
      console.log('|---|---|---|---|---|');
      for (const a of audits) {
        let note = '';
        if (mode === '--local' && LOCAL_EXCLUDED.has(a.id)) note = '로컬 제외';
        else if (INFO_ONLY.has(a.id)) note = '정보';
        const title = String(a.title || '').replace(/\|/g, '\\|').replace(/\s+/g, ' ');
        const dv = String(a.displayValue || '').replace(/\|/g, '\\|').replace(/\s+/g, ' ');
        console.log(`| ${a.id} | ${title} | ${a.score} | ${dv} | ${note} |`);
      }
      console.log('');
    }
    const unsized = pick.lhr.audits['unsized-images'];
    const items = unsized?.details?.items || [];
    if (items.length) {
      console.log('unsized-images 대상:');
      for (const it of items) console.log(`- ${it.node?.selector || '(selector 없음)'}${it.url ? ` — ${it.url}` : ''}`);
      console.log('');
    }
    if (mode === '--prod') {
      // .prose 밖의 이미지(템플릿 이미지)는 이미지 비율 정책(스펙 §5) 위반. 모든 실행을 본다.
      for (const r of list) {
        for (const it of r.lhr.audits['unsized-images']?.details?.items || []) {
          const sel = it.node?.selector || it.url || '(selector 없음)';
          const kind = classifyImage(it);
          const name = r.file.replace(/^.*[\\/]/, '');
          if (kind === 'template') {
            failures.push(`${page} 템플릿 이미지에 크기 속성 없음: ${sel} (${name})`);
          } else if (kind === 'unknown') {
            failures.push(`${page} 크기 속성 없는 이미지가 본문 이미지인지 템플릿 이미지인지 알 수 없음(확인 필요): ${sel}${it.node?.snippet ? ` ${it.node.snippet}` : ''} (${name})`);
          }
        }
      }
    }
  }

  // 6. 판정
  if (mode === '--local') {
    console.log('## 판정\n');
    console.log('로컬 결과로는 합격·불합격을 정하지 않습니다(스펙 §8). 위 표를 기록용으로 남기세요.');
    if (failures.length) {
      console.log('\n참고 — 배포본 기준과 비교하면:');
      for (const f of failures) console.log(`- ${f}`);
    }
    return;
  }

  for (const p of PROD_PAGES) {
    const n = pages.get(p)?.length || 0;
    if (n !== RUNS_PER_PAGE) failures.push(`페이지 ${p}의 실행이 ${n}회입니다(${RUNS_PER_PAGE}회 필요)`);
  }
  console.log('## 판정 (성공 기준 4)\n');
  if (failures.length) {
    console.log('불합격:');
    for (const f of failures) console.log(`- ${f}`);
    process.exitCode = 1;
  } else {
    console.log('합격');
  }
}

main(process.argv.slice(2));
