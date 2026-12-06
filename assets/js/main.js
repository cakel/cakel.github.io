/* 오피스 밸리 — main.js (바닐라 JS, 의존성 없음)
   1. 모바일 메뉴 (스펙 §6 "모바일 메뉴 접근성")
      - 열기: aria-expanded="true", 첫 메뉴 항목으로 포커스
      - Escape: 닫고 토글로 포커스 복귀
      - 메뉴 항목 선택: 닫힘
   JS가 없으면 메뉴는 펼쳐진 상태로 보인다(CSS는 .js 클래스가 있을 때만 접음). */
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
