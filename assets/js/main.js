/* 오피스 밸리 — main.js (바닐라 JS, 의존성 없음)
   1. 모바일 메뉴 (스펙 §6 "모바일 메뉴 접근성")
      - 열기: aria-expanded="true", 첫 메뉴 항목으로 포커스
      - Escape: 닫고 토글로 포커스 복귀
      - 메뉴 항목 선택: 닫힘
   JS가 없으면 메뉴는 펼쳐진 상태로 보인다(CSS는 .js 클래스가 있을 때만 접음).
   2. 지점 갤러리 탭 정지 (_includes/gallery.html)
      - 마크업은 JS 없이도 키보드로 스크롤되도록 tabindex="0"을 가진다.
      - 실제로 가로 스크롤이 생길 때(모바일)만 tabindex를 두고, 스크롤이 없는 그리드(640px 이상)에서는
        아무 동작 없는 탭 정지가 되지 않게 지운다. 창 크기가 바뀌면 다시 판단한다.
   3. 상담 버튼 클릭 이벤트 (스펙 §6 "분석", §7 공통 규칙)
      - data-track="talktalk_click"인 모든 상담 버튼(float·hero·cta·branch-hero) 클릭 시
        gtag('event', 'talktalk_click', { location })를 보낸다.
      - gtag는 GA4 ID가 설정된 production 빌드에만 있으므로 typeof 검사로 오류를 막는다. */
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
    if ((e.key === 'Escape' || e.key === 'Esc') && isOpen()) {
      setOpen(false);
      toggle.focus();
    }
  });

  nav.addEventListener('click', function (e) {
    if (e.target.closest && e.target.closest('a') && isOpen()) setOpen(false);
  });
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

  update();
  window.addEventListener('resize', schedule);
  window.addEventListener('load', schedule);
})();

(function () {
  'use strict';

  document.addEventListener('click', function (e) {
    var el = e.target.closest && e.target.closest('[data-track="talktalk_click"]');
    if (!el) return;
    if (typeof window.gtag === 'function') {
      window.gtag('event', 'talktalk_click', { location: el.getAttribute('data-location') || '' });
    }
  });
})();
