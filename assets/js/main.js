/* 오피스 밸리 — main.js (바닐라 JS, 의존성 없음)
   1. 모바일 메뉴 (스펙 §6 "모바일 메뉴 접근성")
      - 열기: aria-expanded="true", 첫 메뉴 항목으로 포커스
      - Escape: 닫고 토글로 포커스 복귀
      - 메뉴 항목 선택: 닫힘
   JS가 없으면 메뉴는 펼쳐진 상태로 보인다(CSS는 .js 클래스가 있을 때만 접음).
      - html.js는 깜빡임을 막으려고 head.html이 첫 페인트 전에 붙이고, 여기서 토글을 연결한 뒤 js-ready를 붙인다.
        main.js를 못 받거나(script error 이벤트) 3초 또는 load 때까지 js-ready가 없으면 head.html 쪽이 js를 떼어 메뉴를 펼친다.
   2. 지점 갤러리 탭 정지 (_includes/gallery.html)
      - 마크업은 JS 없이도 키보드로 스크롤되도록 tabindex="0"을 가진다.
      - 실제로 가로 스크롤이 생길 때(모바일)만 tabindex를 두고, 스크롤이 없는 그리드(640px 이상)에서는
        아무 동작 없는 탭 정지가 되지 않게 지운다. 창 크기가 바뀌면 다시 판단한다.
   3. 상담 버튼 클릭 이벤트 (스펙 §6 "분석", §7 공통 규칙)
      - data-track="talktalk_click"인 모든 상담 링크(float·hero·cta·branch-hero, 지점 선택 상자의 항목) 클릭 시
        gtag('event', 'talktalk_click', { location, branch })를 보낸다.
      - 지점 선택 상자를 여는 버튼(<summary>)에는 data-track이 없으므로 여는 클릭은 집계되지 않는다.
      - gtag는 GA4 ID가 설정된 production 빌드에만 있으므로 typeof 검사로 오류를 막는다.
   4. 톡톡 지점 선택 상자 (_includes/talktalk-picker.html, 스펙 §6 — 2026-12-08 사용자 결정)
      - <details data-tt-picker>는 JS 없이도 Enter·Space·클릭으로 열리고 닫힌다. 여기서는 다음만 더한다:
        <summary>에 aria-expanded 동기화, 하나를 열면 다른 상자는 닫기, Escape로 닫고 그 상자의 버튼으로 포커스 복귀,
        상자 바깥 클릭·항목(링크) 선택 시 닫기, 상자를 열면 모바일 메뉴 닫기,
        열린 플로팅 목록 높이를 <body>의 --tt-panel-h로 넣기(CSS 16절이 그만큼 푸터 아래 여백을 늘려 페이지 끝 마지막 줄을 가리지 않게).
      - Escape는 한 번에 하나만 처리한다: 포커스가 열린 상자 안에 있으면 그 상자만 닫고 그 버튼으로 포커스를 돌린 뒤
        preventDefault — 메뉴 처리(1번)는 e.defaultPrevented면 건너뛴다. 포커스가 상자 밖에 있으면 상자는 닫되 포커스는 옮기지 않는다
        (아무 곳에도 포커스가 없을 때만 버튼으로). 상자 처리는 capture 단계라 메뉴 처리보다 먼저 돈다.
   5. 지점 페이지 안 네이버 지도 (_layouts/branch.html의 .branch-map — 2026-12-09 사용자 결정)
      - 상자는 site.yml의 naver_maps_client_id와 지점 map_latlng가 둘 다 있을 때만 있다. 없으면 아무것도 하지 않는다.
      - 지도 스크립트(네이버 클라우드 Maps JavaScript API v3)는 페이지를 열 때 받지 않는다. 페이지 load가 끝난 뒤부터
        상자를 지켜보다가(IntersectionObserver, 화면 위아래 200px 여유), 다음 중 하나일 때 한 번만 넣는다(첫 로딩 성능 보호).
        ① 사용자가 페이지를 스크롤했고 상자가 화면에서 200px 안쪽에 있음
        ② 스크롤하지 않았어도 상자의 1/4 이상이 이미 화면에 보임(큰 화면)
        "가까이 있음"만으로 받지 않는 이유(2026-12-09 실측): 군포점 상자는 휴대폰에서 화면 바로 아래(375×800에서 위쪽 876px)라
        200px 여유만 두면 스크롤 없이 곧바로 받았고, Lighthouse 모바일 성능이 94~98 → 83~92로 떨어졌다.
        IntersectionObserver가 없는 브라우저는 페이지 load 뒤에 바로 넣는다.
      - 주소의 키 이름은 ncpKeyId(2025년 콘솔 통합 뒤 새로 받은 Client ID용). 예전 키는 ncpClientId였지만 새 키에는 쓰지 않는다.
      - 지도는 마우스 휠로 확대·축소하지 않는다(scrollWheel: false) — 페이지를 스크롤하다 지도에 갇히지 않게.
        대신 +·- 확대 버튼을 켠다(zoomControl: true, 기본값은 꺼짐).
      - 스크립트를 못 받거나(error), 지도 생성 중 오류가 나거나, 네이버가 인증 실패를 알리면(window.navermap_authFailure)
        만든 지도가 있으면 map.destroy()로 이벤트까지 지운 뒤 상자 안을 짧은 안내 문구로 바꾼다.
        아래 "네이버 지도에서 보기" 버튼은 그대로 남고, 버튼이 없는 지점(map_url 없음)이면 버튼 안내 문장은 뺀다. */
(function () {
  'use strict';

  var toggle = document.querySelector('.site-header__toggle');
  var nav = document.getElementById('site-nav');
  if (!toggle || !nav) return;

  function isOpen() {
    return toggle.getAttribute('aria-expanded') === 'true';
  }

  function setOpen(open) {
    toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
    toggle.setAttribute('aria-label', open ? '메뉴 닫기' : '메뉴 열기');
    nav.classList.toggle('is-open', open);
  }

  toggle.addEventListener('click', function () {
    var open = !isOpen();
    setOpen(open);
    if (open) {
      var first = nav.querySelector('a');
      if (first) first.focus();
    }
  });

  document.addEventListener('keydown', function (e) {
    if (e.defaultPrevented) return; // 지점 선택 상자가 이미 처리함(4번)
    if ((e.key === 'Escape' || e.key === 'Esc') && isOpen()) {
      setOpen(false);
      toggle.focus();
    }
  });

  // 플로팅 지점 선택 상자가 열리면(4번) 메뉴를 닫아 둘이 함께 열려 있지 않게 한다
  document.addEventListener('tt:picker-open', function () {
    if (isOpen()) setOpen(false);
  });

  nav.addEventListener('click', function (e) {
    if (e.target.closest && e.target.closest('a') && isOpen()) setOpen(false);
  });

  // 토글이 동작할 준비가 끝났음을 알린다. 이것이 없으면 head.html이 load 때 .js를 떼어 메뉴를 펼친다.
  document.documentElement.classList.add('js', 'js-ready');
})();

(function () {
  'use strict';

  var lists = document.querySelectorAll('.gallery__list');
  if (!lists.length) return;

  function update() {
    for (var i = 0; i < lists.length; i++) {
      var el = lists[i];
      if (el.scrollWidth > el.clientWidth + 1) {
        el.setAttribute('tabindex', '0');
      } else {
        el.removeAttribute('tabindex');
      }
    }
  }

  var pending = false;
  function schedule() {
    if (pending) return;
    pending = true;
    window.requestAnimationFrame(function () {
      pending = false;
      update();
    });
  }

  // 처음 실행 때 바로 update()를 부르면 scrollWidth를 읽느라 페이지 첫 전체 레이아웃을 이 스크립트 안에서
  // 강제로 하게 되어, 긴 작업(TBT)으로 잡힌다(2026-12-08 실사이트 /gunpo/ 실측). ResizeObserver는 레이아웃이
  // 끝난 뒤에 콜백을 부르므로 그때 읽으면 레이아웃을 다시 하지 않는다. 목록과 첫 사진 칸을 함께 관찰해
  // 화면 폭이 바뀌어 사진 칸 크기·배치(가로 스크롤 ↔ 2열)가 바뀔 때도 다시 판정한다.
  if (typeof window.ResizeObserver === 'function') {
    var ro = new window.ResizeObserver(update);
    for (var i = 0; i < lists.length; i++) {
      ro.observe(lists[i]);
      if (lists[i].firstElementChild) ro.observe(lists[i].firstElementChild);
    }
  } else {
    window.addEventListener('resize', schedule);
    window.addEventListener('load', schedule);
  }
})();

(function () {
  'use strict';

  document.addEventListener('click', function (e) {
    var el = e.target.closest && e.target.closest('[data-track="talktalk_click"]');
    if (!el) return;
    if (typeof window.gtag === 'function') {
      window.gtag('event', 'talktalk_click', {
        location: el.getAttribute('data-location') || '',
        branch: el.getAttribute('data-branch') || ''
      });
    }
  });
})();

(function () {
  'use strict';

  var pickers = document.querySelectorAll('details[data-tt-picker]');
  if (!pickers.length) return;

  function trigger(d) {
    return d.querySelector('summary');
  }

  function sync(d) {
    var s = trigger(d);
    if (s) s.setAttribute('aria-expanded', d.open ? 'true' : 'false');
  }

  // 열린 플로팅 목록의 실제 높이를 CSS에 알린다(푸터 아래 여백, CSS 16절)
  function measure() {
    var open = document.querySelector('details.talktalk-float[open] .tt-picker__panel');
    if (open) document.body.style.setProperty('--tt-panel-h', Math.ceil(open.getBoundingClientRect().height) + 'px');
  }

  // 모바일 메뉴(1번)에 알려 닫게 한다. 토글을 click()하면 그 클릭이 아래 '바깥 클릭'으로 잡혀 방금 연 상자가 닫히므로 이벤트로 알린다.
  function closeNav() {
    document.dispatchEvent(new CustomEvent('tt:picker-open'));
  }

  function closeAll(except) {
    for (var i = 0; i < pickers.length; i++) {
      if (pickers[i] !== except && pickers[i].open) pickers[i].open = false;
    }
  }

  for (var i = 0; i < pickers.length; i++) {
    sync(pickers[i]);
    // 클릭(Enter·Space 포함) 순간에 바뀔 상태로 먼저 맞춘다(기본 동작이 open을 뒤집기 직전).
    // toggle 이벤트는 한 박자 늦게 오므로 그때 실제 상태로 다시 맞춘다.
    trigger(pickers[i]).addEventListener('click', function (e) {
      var s = e.currentTarget;
      s.setAttribute('aria-expanded', s.parentNode.open ? 'false' : 'true');
    });
    pickers[i].addEventListener('toggle', function (e) {
      var d = e.currentTarget;
      sync(d);
      if (d.open) {
        closeAll(d);
        closeNav();
        if (d.classList.contains('talktalk-float')) measure();
      }
    });
  }

  window.addEventListener('resize', measure);

  document.addEventListener('keydown', function (e) {
    if (e.key !== 'Escape' && e.key !== 'Esc') return;
    var active = document.activeElement;
    var nothingFocused = !active || active === document.body || active === document.documentElement;
    for (var i = 0; i < pickers.length; i++) {
      var d = pickers[i];
      if (!d.open) continue;
      d.open = false;
      sync(d);
      if (d.contains(active)) {
        trigger(d).focus();
        e.preventDefault();
      } else if (nothingFocused) {
        trigger(d).focus();
      }
    }
  }, true);

  document.addEventListener('click', function (e) {
    var inside = e.target.closest && e.target.closest('details[data-tt-picker]');
    if (inside && e.target.closest('a')) {
      // 항목 선택: 링크의 기본 동작(새 창 열기)이 끝난 뒤 상자를 닫는다
      window.setTimeout(function () { inside.open = false; sync(inside); }, 0);
      return;
    }
    closeAll(inside);
  });
})();

(function () {
  'use strict';

  var boxes = document.querySelectorAll('.branch-map[data-client-id]');
  if (!boxes.length) return;

  var SDK = 'https://oapi.map.naver.com/openapi/v3/maps.js?ncpKeyId=';
  var state = 'idle'; // idle → loading → ready | failed
  var made = []; // 만든 지도(실패 때 destroy)

  function message(box, text) {
    box.textContent = '';
    var p = document.createElement('p');
    p.className = 'branch-map__msg';
    p.setAttribute('role', 'status');
    p.textContent = text;
    box.appendChild(p);
  }

  function fail() {
    state = 'failed';
    for (var m = 0; m < made.length; m++) {
      try { made[m].destroy(); } catch (err) { /* 이미 지워졌거나 destroy가 없음 */ }
    }
    made = [];
    for (var i = 0; i < boxes.length; i++) {
      var box = boxes[i];
      var hasButton = box.parentNode && box.parentNode.querySelector('.info__actions a');
      // 인증 실패 때 네이버가 상자에 남긴 인라인 스타일(인증 실패 무늬 배경)과 tabindex를 지운다
      box.removeAttribute('style');
      box.removeAttribute('tabindex');
      box.setAttribute('data-state', 'failed');
      message(box, '지도를 불러오지 못했습니다.' + (hasButton ? ' 아래 ‘네이버 지도에서 보기’ 버튼을 이용해 주세요.' : ''));
    }
  }

  // 네이버 지도 API가 인증 실패(등록되지 않은 주소·잘못된 Client ID) 때 부르는 전역 함수
  window.navermap_authFailure = fail;

  // 마커는 누를 수 없게 만들어도(clickable: false) SDK가 마커 그림에 <area href="#">를 붙이고
  // 이름을 "마커의 경위도는 경도,위도 입니다."로 단다(alt는 SDK가 나중에 다시 써서 바꿀 수 없다).
  // 눌러도 아무 일이 없는 링크이므로 Tab 순서와 화면 낭독기에서 뺀다. 지점 이름은 지도 상자의
  // aria-label("○○점 위치 지도")이 이미 알려 준다. SDK 구조가 바뀌어도 지도는 그대로 둔다.
  function hideMarkerLink(marker) {
    try {
      var el = marker.getElement && marker.getElement();
      var areas = el ? el.querySelectorAll('area') : [];
      for (var k = 0; k < areas.length; k++) {
        areas[k].setAttribute('tabindex', '-1');
        areas[k].setAttribute('aria-hidden', 'true');
      }
    } catch (e) { /* 실패해도 지도는 그대로 */ }
  }

  function init() {
    if (state !== 'loading') return;
    var maps = window.naver && window.naver.maps;
    if (!maps || typeof maps.Map !== 'function') { fail(); return; }
    try {
      for (var i = 0; i < boxes.length; i++) {
        var box = boxes[i];
        var center = new maps.LatLng(parseFloat(box.getAttribute('data-lat')), parseFloat(box.getAttribute('data-lng')));
        box.textContent = '';
        var map = new maps.Map(box, { center: center, zoom: 16, scrollWheel: false, zoomControl: true });
        made.push(map);
        var marker = new maps.Marker({ position: center, map: map, clickable: false });
        hideMarkerLink(marker);
        box.setAttribute('data-state', 'ready');
      }
      state = 'ready';
    } catch (err) {
      fail();
    }
  }

  function load() {
    if (state !== 'idle') return;
    state = 'loading';
    for (var i = 0; i < boxes.length; i++) boxes[i].setAttribute('data-state', 'loading');
    var s = document.createElement('script');
    s.src = SDK + encodeURIComponent(boxes[0].getAttribute('data-client-id'));
    s.async = true;
    s.addEventListener('load', init);
    s.addEventListener('error', fail);
    document.head.appendChild(s);
  }

  // 스크롤은 load 전부터 기록한다(load 전에 내린 경우도 ①로 본다)
  var near = false;
  var scrolled = false;
  var io = null;

  function maybe() {
    if (!io || !near || !scrolled || state !== 'idle') return;
    io.disconnect();
    window.removeEventListener('scroll', onScroll);
    load();
  }

  function onScroll() {
    scrolled = true;
    maybe();
  }

  window.addEventListener('scroll', onScroll, { passive: true });

  function watch() {
    if (typeof window.IntersectionObserver !== 'function') {
      window.removeEventListener('scroll', onScroll);
      load();
      return;
    }
    io = new window.IntersectionObserver(function (entries) {
      near = false;
      for (var i = 0; i < entries.length; i++) {
        var e = entries[i];
        if (!e.isIntersecting) continue;
        near = true;
        // ② 이미 1/4 이상 보이면 스크롤을 기다리지 않는다
        var r = e.boundingClientRect;
        var vh = window.innerHeight || document.documentElement.clientHeight;
        var shown = Math.min(r.bottom, vh) - Math.max(r.top, 0);
        if (shown >= r.height / 4) scrolled = true;
      }
      maybe();
    }, { rootMargin: '200px 0px' });
    for (var j = 0; j < boxes.length; j++) io.observe(boxes[j]);
  }

  if (document.readyState === 'complete') {
    watch();
  } else {
    window.addEventListener('load', watch);
  }
})();
