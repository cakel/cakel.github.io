# frozen_string_literal: true

# 콘텐츠 검증 플러그인 — 스펙 docs/spec/officevalley-site.md §5 "콘텐츠 검증 규칙"
#
# 소유자가 YAML·Markdown을 고치다 생기는 실수(필드 누락, 타입, 슬러그·경로·대소문자, front matter 누락 등)를
# 빌드 실패 + 한국어 메시지로 바꾼다. 위반을 모두 모아 출력한 뒤 빌드를 멈춘다(로컬·CI 공통).
#
# 구현 범위: :post_read 규칙 0~10·13·14 (T3, 지점별 톡톡 주소는 2026-12-08), :post_render 규칙 11(메타 존재·중복, T8)·12(렌더링된 본문 링크, T5).
# 2026-12-11 추가(직원 답변 반영, docs/plan-staff-reply.md):
#   - 규칙 4: 지점 booking(네이버 예약 큰 버튼 목록), addresses(추가 주소 목록), gallery[].label(사진 위 작은 표시),
#             plans[].price는 선택(예약 안내 카드는 요금 없이도 됨)
#   - 규칙 6: addresses[].map_url도 map_url과 같은 네이버 지도 주소 규칙
#   - 규칙 8: 지점 phone(선택, site.yml phone과 같은 형식. 없으면 경고)
#   - 규칙 13: 네이버 예약 주소(booking[].url, plans[].booking_url) — https://booking.naver.com/booking/…
#   - 규칙 14: 옮긴 주소 안내 페이지(redirects/ 폴더, layout: redirect) — permalink·redirect_to·title·description
#
# 원칙
# - 타입부터 검사한 뒤 값에 접근한다(예상과 다른 타입도 Ruby 예외 대신 한국어 위반으로 보고).
# - "비어 있음"(스펙 §5) = nil 또는 strip 후 빈 문자열. blank? 도우미는 빈 목록·빈 맵도 비어 있음으로 보지만,
#   그런 값이 오는 자리(image, talktalk_url)는 어차피 실패로 보고되므로 결과(빌드 실패)는 같다.
# - 선택 항목은 비어 있으면 "없음"으로 통과, 값이 있을 때만 타입·형식 검사.
# - 문자열 필드는 String 타입이어야 한다(따옴표 없는 숫자·날짜·true/false는 "따옴표로 감싸세요").

require "uri"
require "safe_yaml/load"
require "kramdown"
require "kramdown-parser-gfm"

module OfficeValley
  module ContentValidator
    BRANCH_DIR = "_branches"
    SLUG_FILE = /\A[a-z0-9]+(-[a-z0-9]+)*\.md\z/.freeze
    RESERVED_SLUGS = %w[assets docs 404 index sitemap robots feed scripts admin].freeze
    IGNORED_NAMES = %w[desktop.ini thumbs.db].freeze # .gitignore와 같은 OS 잡파일 (대소문자 무시)
    BOM = "\xEF\xBB\xBF".b.freeze

    BRANCH_KEYS = %w[title short description order region thumbnail hero_image image address address_label addresses
                     map_url map_latlng talktalk_url phone hours transport booking plans facilities gallery].freeze
    PLAN_KEYS = %w[name price note booking_url].freeze
    BOOKING_KEYS = %w[label url].freeze
    ADDRESS_KEYS = %w[label address map_url].freeze
    FACILITY_KEYS = %w[label icon].freeze
    GALLERY_KEYS = %w[src alt label].freeze
    GALLERY_LABEL_MAX = 12 # 사진 위 작은 표시(예: "참고 사진"). 길면 휴대폰 사진을 가리므로 12자까지
    ADDRESS_LABEL_MAX = 12 # 주소 앞 이름(예: "1지점")
    BOOKING_HOSTS = %w[booking.naver.com].freeze
    PHONE_RE = /\A(?=.*\d)[0-9\-+ ]+\z/.freeze
    REDIRECT_DIR = "redirects/"

    HOME_KEYS = %w[hero features faq bottom_cta].freeze
    HOME_HERO_KEYS = %w[title image image_small cta_label].freeze
    HOME_FEATURE_KEYS = %w[icon title text].freeze
    HOME_FAQ_KEYS = %w[q a].freeze
    HOME_BOTTOM_KEYS = %w[title cta_label].freeze

    SITE_KEYS = %w[talktalk_url require_talktalk talktalk_icon talktalk_icon_size naver_maps_client_id phone analytics business].freeze
    ANALYTICS_KEYS = %w[ga4_id naver_wcs_id].freeze
    BUSINESS_KEYS = %w[name ceo registration_no address email].freeze

    IMAGE_PREFIX = "/assets/images/"
    IMAGE_EXTS = %w[.jpg .jpeg .png .webp .svg].freeze
    SHARE_IMAGE_EXTS = %w[.jpg .jpeg .png].freeze
    MAP_HOSTS = %w[map.naver.com m.map.naver.com place.naver.com m.place.naver.com naver.me].freeze
    MAX_TABLE_COLS = 10 # 규칙 9 권장 상한: 320px에서 한글 11칸까지는 넘치지 않지만 영문·넓은 글자 11칸은 본문 폭을 넘음(T9 실측)
    FAIL_TABLE_COLS = 12 # 규칙 9 실패 하한: 한글 표도 12칸부터 320px에서 가로 스크롤이 생김(T9 실측). 사용자 결정 2026-12-08

    REQUIRED_STATIC = [
      "assets/images/common/og.png",
      "assets/images/common/favicon.svg",
      # R4 ② 결과 폰트 (스펙 §12 R4)
      "assets/fonts/OVHeading-Bold.woff2",
      "assets/fonts/OFL-GmarketSans.txt",
      # 본문 폰트 OV Body (2026-12-10 셀프 호스팅, 스펙 §2) — 다시 만들기: scripts/build-body-font.py
      "assets/fonts/OVBody-Variable.woff2",
      "assets/fonts/OVBody-Variable-ext.woff2",
      "assets/fonts/OFL-Pretendard.txt",
    ].freeze
    IMAGE_MAX_BYTES = 500 * 1024
    IMAGE_WARN_BYTES = 300 * 1024

    # ── unlinked_html 문법 (scripts/check-links.mjs와 같은 규칙·같은 테스트 벡터) ──────────
    # ① "이름*.html": 사이트 루트의 파일, 이름(1글자 이상)으로 시작하고 .html로 끝남
    # ② "폴더/": 사이트 루트 바로 아래 한 구간 폴더 아래의 모든 파일(깊이 무관)
    # 비교 대상은 앞의 /를 뗀 사이트 기준 경로, 대소문자 구분
    UNLINKED_FILE = %r!\A([^/*\s]+)\*\.html\z!.freeze
    UNLINKED_DIR = %r!\A[^/*\s]+/\z!.freeze

    def self.valid_unlinked_pattern?(pattern)
      pattern.is_a?(String) && !pattern.start_with?("/") &&
        (UNLINKED_FILE.match?(pattern) || UNLINKED_DIR.match?(pattern))
    end

    def self.matches_unlinked?(rel_path, patterns)
      patterns.any? do |p|
        next false unless p.is_a?(String)

        if (m = UNLINKED_FILE.match(p))
          !rel_path.include?("/") && rel_path.start_with?(m[1]) && rel_path.end_with?(".html")
        elsif UNLINKED_DIR.match?(p)
          rel_path.start_with?(p)
        else
          false
        end
      end
    end

    # 빌드마다 실행하는 자체 검사 (스펙 §5 테스트 벡터)
    def self.self_test!
      patterns = ["google*.html", "naver*.html", "admin/"]
      vectors = {
        "google123.html" => true, "Google123.html" => false, "sub/google1.html" => false,
        "admin/index.html" => true, "admin/a/b.html" => true, "admin-x.html" => false,
        "administrator/x.html" => false,
      }
      syntax = {
        "google*.html" => true, "admin/" => true, "a/b/" => false, "*.html" => false,
        "/admin/" => false, "admin" => false, "google*.htm" => false, "go*gle*.html" => false,
      }
      bad = vectors.reject { |path, exp| matches_unlinked?(path, patterns) == exp }.keys +
            syntax.reject { |pat, exp| valid_unlinked_pattern?(pat) == exp }.keys
      return if bad.empty?

      raise Jekyll::Errors::FatalException, "검증 플러그인 자체 검사 실패(unlinked_html 매칭): #{bad.join(', ')}"
    end

    # ── 공통 도우미 ───────────────────────────────────────────
    def self.blank?(value)
      case value
      when nil then true
      when String then value.strip.empty?
      when Array, Hash then value.empty?
      else false
      end
    end

    def self.describe_type(value)
      case value
      when Integer, Float then "숫자"
      when true, false then "true/false"
      when Date, Time then "날짜"
      when Array then "목록"
      when Hash then "맵(키: 값)"
      when nil then "빈 값"
      when String then "문자열"
      else value.class.name
      end
    end

    def self.scalar_non_string?(value)
      value.is_a?(Integer) || value.is_a?(Float) || value == true || value == false ||
        value.is_a?(Date) || value.is_a?(Time)
    end

    class Report
      attr_reader :errors, :warnings

      def initialize
        @errors = []
        @warnings = []
      end

      def error(rule, where, message)
        @errors << "[규칙 #{rule}] #{where}: #{message}"
      end

      def warn(rule, where, message)
        @warnings << "[규칙 #{rule}] #{where}: #{message}"
      end

      # 문자열 필드 검사. required면 비어 있으면 실패. 반환: 검사를 통과한 문자열(strip 전 원래 값) 또는 nil
      def string(rule, where, key, value, required:)
        if value.nil? || (value.is_a?(String) && value.strip.empty?)
          error(rule, where, "#{key}: 비어 있으면 안 됩니다(필수 항목)") if required
          return nil
        end
        if ContentValidator.scalar_non_string?(value)
          error(rule, where, "#{key}: 문자열이어야 하는데 #{ContentValidator.describe_type(value)}(#{value.inspect})로 읽혔습니다 — 값을 따옴표로 감싸세요(예: #{key}: \"…\"). 따옴표가 없으면 0으로 시작하는 숫자는 다른 수(8진수)로 바뀌어 읽힙니다")
          return nil
        end
        unless value.is_a?(String)
          error(rule, where, "#{key}: 문자열이어야 하는데 #{ContentValidator.describe_type(value)}입니다")
          return nil
        end
        value
      end

      def unknown_keys(rule, where, hash, allowed, label = nil, example: nil)
        (hash.keys.map(&:to_s) - allowed).each do |k|
          error(rule, where, "#{label ? "#{label}의 " : ''}알 수 없는 키 \"#{k}\" — 오타인지 확인하세요#{example ? "(예: #{example})" : ''}. 쓸 수 있는 키: #{allowed.join(', ')}")
        end
      end
    end

    # ── 진입점 ────────────────────────────────────────────────
    def self.run(site)
      self_test!
      link_self_test!
      r = Report.new
      static_paths = site.static_files.map { |f| f.relative_path.to_s.tr("\\", "/").delete_prefix("/") }
      ctx = { site: site, report: r, static: static_paths.to_h { |p| [p, true] }, talktalk_branches: [] }

      check_config(ctx)          # 규칙 0
      check_branches(ctx)        # 규칙 1~6(6: map_url·map_latlng·addresses[].map_url), 8(지점 talktalk_url·phone 형식), 9, 13(예약 주소)
      check_home(ctx)            # 규칙 5, 7
      check_site_data(ctx)       # 규칙 8 (지점 정보를 쓰는 require_talktalk 판정 포함 — check_branches 뒤에 둠)
      check_static_files(ctx)    # 규칙 10
      check_redirects(ctx)       # 규칙 14

      r.warnings.each { |w| Jekyll.logger.warn "콘텐츠 검증 경고:", w }
      return if r.errors.empty?

      Jekyll.logger.error "콘텐츠 검증 실패:", "#{r.errors.size}건 — 아래 내용을 고친 뒤 다시 빌드하세요"
      r.errors.each { |e| Jekyll.logger.error "", "- #{e}" }
      raise Jekyll::Errors::FatalException,
            "콘텐츠 검증 실패 #{r.errors.size}건 (위 [규칙 N] 메시지 참고, 규칙 설명: docs/spec/officevalley-site.md §5)"
    end

    # ── 규칙 0: _config.yml ───────────────────────────────────
    def self.check_config(ctx)
      site = ctx[:site]
      r = ctx[:report]
      cfg = site.config
      where = "_config.yml"
      %w[title tagline description].each { |k| r.string(0, where, k, cfg[k], required: true) }

      baseurl = cfg["baseurl"]
      unless baseurl.nil? || baseurl == ""
        r.error(0, where, "baseurl은 항상 빈 값(\"\")이어야 합니다 — 현재 #{baseurl.inspect} (루트 배포 전용)")
      end

      if Jekyll.env == "production"
        url = cfg["url"]
        if !url.is_a?(String) || url.strip.empty?
          r.error(0, where, "url이 비어 있습니다 (예: https://cakel.github.io)")
        else
          begin
            u = URI.parse(url)
            ok = u.scheme == "https" && !u.host.to_s.empty? && u.path.to_s.empty? &&
                 u.query.nil? && u.fragment.nil? && u.userinfo.nil? && url == url.strip
            unless ok
              r.error(0, where, "url은 https://로 시작하고 끝에 /나 하위 경로가 없어야 합니다 — 현재 #{url.inspect} (예: https://cakel.github.io)")
            end
          rescue URI::Error
            r.error(0, where, "url을 주소로 읽을 수 없습니다 — 현재 #{url.inspect}")
          end
        end
      end

      patterns = cfg["unlinked_html"]
      patterns = [] if patterns.nil?
      unless patterns.is_a?(Array)
        r.error(0, where, "unlinked_html은 목록이어야 합니다 — 현재 #{describe_type(patterns)}")
        patterns = [] # unlinked_html 관련 검사만 건너뛰고 아래 defaults image 검사는 계속(위반을 모두 모아 보고)
      end
      bad = patterns.reject { |p| valid_unlinked_pattern?(p) }
      bad.each do |p|
        r.error(0, where, "unlinked_html 항목 형식 오류 #{p.inspect} — \"이름*.html\"(이름 1글자 이상) 또는 \"폴더/\"(루트 바로 아래 한 구간)만 쓸 수 있습니다")
      end
      good = patterns - bad
      ctx[:unlinked] = good

      defaults = cfg["defaults"].is_a?(Array) ? cfg["defaults"] : []
      good.each do |p|
        found = defaults.any? do |d|
          d.is_a?(Hash) && d["scope"].is_a?(Hash) && d["scope"]["path"] == p &&
            d["values"].is_a?(Hash) && d["values"]["sitemap"] == false
        end
        r.error(0, where, "unlinked_html 항목 #{p.inspect}과 같은 path의 defaults(sitemap: false)가 없습니다") unless found
      end

      # 규칙 5: defaults의 공유 이미지(image)도 지점 image와 같은 조건(경로·jpg/png·파일 존재)
      defaults.each_with_index do |d, i|
        next unless d.is_a?(Hash) && d["values"].is_a?(Hash) && d["values"].key?("image")

        img = d["values"]["image"]
        if blank?(img)
          r.error(5, where, "defaults[#{i}].values.image 값이 비어 있습니다 — 기본 공유 이미지 경로를 쓰세요(예: /assets/images/common/og.png)")
        else
          check_image(ctx, 5, where, "defaults[#{i}].values.image", img, SHARE_IMAGE_EXTS, required: true)
        end
      end

      site.pages.each do |page|
        rel = page.relative_path.to_s.tr("\\", "/").delete_prefix("/")
        next unless matches_unlinked?(rel, good)
        next unless page.data["permalink"]

        r.error(0, rel, "unlinked_html 항목에 해당하는 파일은 permalink를 쓸 수 없습니다(소스 경로와 출력 경로가 같아야 함)")
      end
    end

    # ── 규칙 1~6, 8(지점 talktalk_url·phone), 9, 13: 지점 컬렉션 ──────────
    def self.check_branches(ctx)
      site = ctx[:site]
      r = ctx[:report]
      coll = site.collections["branches"]
      dir = coll ? coll.directory : site.in_source_dir(BRANCH_DIR)

      unless File.directory?(dir)
        r.error(1, "#{BRANCH_DIR}/", "지점 폴더가 없습니다 — 지점 문서 0개 (지점은 최소 1개 있어야 합니다)")
        return
      end

      candidates = []
      Dir.children(dir).sort.each do |name|
        next if name.start_with?(".") || name.end_with?("~") || IGNORED_NAMES.include?(name.downcase)

        rel = "#{BRANCH_DIR}/#{name}"
        full = File.join(dir, name)
        if File.directory?(full)
          r.error(1, rel, "하위 폴더는 쓸 수 없습니다 — 지점 파일은 #{BRANCH_DIR}/ 바로 아래에 두세요")
          next
        end
        unless SLUG_FILE.match?(name)
          r.error(1, rel, "파일 이름은 영문 소문자·숫자·하이픈과 .md 확장자만 쓸 수 있습니다(예: gunpo.md, hwaseong-byeongjeom.md)")
          next
        end
        slug = name.delete_suffix(".md")
        if RESERVED_SLUGS.include?(slug) || slug.start_with?("google", "naver")
          r.error(1, rel, "\"#{slug}\"는 예약된 이름이라 지점 파일 이름으로 쓸 수 없습니다(#{RESERVED_SLUGS.join(', ')}, google·naver로 시작하는 이름)")
          next
        end
        candidates << [slug, rel, full]
      end

      branches = []
      candidates.each do |slug, rel, full|
        bytes = File.binread(full)
        if bytes.start_with?(BOM)
          r.error(1, rel, "파일 맨 앞에 UTF-8 BOM이 있습니다 — 편집기에서 \"BOM 없는 UTF-8\"로 저장하세요")
          next
        end
        text = File.read(full, **site.file_read_opts)
        m = Jekyll::Document::YAML_FRONT_MATTER_REGEXP.match(text)
        unless m
          r.error(1, rel, "front matter(맨 위의 --- 로 둘러싼 정보 블록)가 없습니다")
          next
        end
        raw = SafeYAML.load(m[1])
        raw = {} if raw.nil? || raw == false
        unless raw.is_a?(Hash)
          r.error(2, rel, "front matter는 \"키: 값\" 형식이어야 합니다")
          next
        end
        branches << { slug: slug, rel: rel, data: raw, body: m.post_match }
      end

      # front matter가 없어 정적 파일로 분류된 항목 (위에서 이름 규칙을 통과했지만 문서가 아닌 것)
      if coll
        ignored = ->(f) { n = File.basename(f.relative_path.to_s); n.start_with?(".") || n.end_with?("~") || IGNORED_NAMES.include?(n.downcase) }
        stray = coll.files.reject(&ignored).map { |f| f.relative_path.to_s.tr("\\", "/").delete_prefix("/") }
        reported = candidates.map { |c| c[1] }
        (stray - reported).each do |rel|
          r.error(1, rel, "지점 문서로 인식되지 않은 파일입니다(front matter 없음 또는 .md가 아님)")
        end
      end

      docs = coll ? coll.docs : []
      if candidates.empty?
        r.error(1, "#{BRANCH_DIR}/", "지점 문서가 0개입니다 — 지점은 최소 1개 있어야 합니다")
      elsif branches.size != docs.size
        r.error(1, "#{BRANCH_DIR}/", "유효한 지점 파일 #{branches.size}개 중 사이트에 나오는 문서가 #{docs.size}개입니다 — published·date 등으로 빠지는 문서가 없는지 확인하세요")
      end

      orders = Hash.new { |h, k| h[k] = [] }
      branches.each do |b|
        check_branch(ctx, b, docs)
        o = b[:data]["order"]
        orders[o] << b[:rel] if o.is_a?(Integer)
      end
      orders.each do |o, rels|
        next if rels.size < 2

        r.error(3, rels.join(", "), "order 값 #{o}이(가) 중복됩니다 — 지점마다 다른 정수를 쓰세요")
      end
    end

    def self.check_branch(ctx, b, docs)
      r = ctx[:report]
      rel = b[:rel]
      d = b[:data]

      # 규칙 2: 키 허용 목록 + 필수 문자열
      r.unknown_keys(2, rel, d, BRANCH_KEYS, example: "hour → hours")
      %w[title short description region address].each { |k| r.string(2, rel, k, d[k], required: true) }

      doc = docs.find { |x| File.basename(x.relative_path.to_s) == "#{b[:slug]}.md" }
      if doc && doc.url != "/#{b[:slug]}/"
        r.error(2, rel, "주소가 /#{b[:slug]}/ 이어야 하는데 #{doc.url}입니다")
      end

      # 규칙 3: order
      o = d["order"]
      if o.nil?
        r.error(3, rel, "order가 없습니다(필수, 따옴표 없는 정수. 예: order: 1)")
      elsif !o.is_a?(Integer)
        r.error(3, rel, "order는 따옴표 없는 정수여야 합니다 — 현재 #{o.inspect}(#{describe_type(o)}). 예: order: 1")
      end

      # 규칙 5: 이미지 경로
      check_image(ctx, 5, rel, "thumbnail", d["thumbnail"], IMAGE_EXTS, required: true)
      check_image(ctx, 5, rel, "hero_image", d["hero_image"], IMAGE_EXTS, required: true)
      if d.key?("image")
        if blank?(d["image"])
          r.error(5, rel, "image: 값이 비어 있습니다 — 공유 이미지를 쓰지 않을 때는 image 줄을 통째로 지우세요(빈 값은 기본 공유 이미지를 없앱니다)")
        else
          check_image(ctx, 5, rel, "image", d["image"], SHARE_IMAGE_EXTS, required: true)
        end
      end

      # 규칙 6: 지도 링크·지도 좌표(2026-12-09 사용자 결정: 페이지 안 네이버 지도)
      check_map_url(ctx, rel, d["map_url"])
      check_map_latlng(ctx, rel, d["map_latlng"])

      # 규칙 4·6: 주소 여러 곳(2026-12-11). address는 대표 주소(검색·지점 카드에 쓰임, 필수 — 규칙 2),
      # address_label은 대표 주소 앞 이름(선택, 예: "1지점"), addresses는 그 아래에 더 보여 줄 주소 목록(선택).
      check_short_label(r, 4, rel, "address_label", d["address_label"], ADDRESS_LABEL_MAX, required: false)
      check_list(ctx, rel, "addresses", d["addresses"], required: false) do |item, label|
        next r.error(4, rel, "#{label}: 각 항목은 label·address를 가진 맵이어야 합니다(map_url은 선택)") unless item.is_a?(Hash)

        r.unknown_keys(2, rel, item, ADDRESS_KEYS, label, example: "adress → address")
        check_short_label(r, 4, rel, "#{label}.label", item["label"], ADDRESS_LABEL_MAX, required: true)
        r.string(4, rel, "#{label}.address", item["address"], required: true)
        check_map_url(ctx, rel, item["map_url"], key: "#{label}.map_url")
      end

      # 규칙 8: 지점 톡톡 주소(선택, 2026-12-08 사용자 결정). site.yml의 talktalk_url과 같은 형식 규칙(같은 함수).
      # require_talktalk 판정(유효 URL = 지점 주소, 없으면 공통 주소)은 site.yml을 읽은 뒤 check_site_data에서 한다.
      tt = r.string(8, rel, "talktalk_url", d["talktalk_url"], required: false)
      check_talktalk_url(r, rel, tt.strip) if tt
      ctx[:talktalk_branches] << { rel: rel, title: d["title"], blank: blank?(d["talktalk_url"]) }

      # 규칙 8: 지점 전화번호(선택, 2026-12-11). site.yml의 phone과 같은 형식. 없으면 전화 버튼이 빠지므로 경고
      if blank?(d["phone"]) && !d["phone"].is_a?(Array) && !d["phone"].is_a?(Hash)
        r.warn(8, rel, "phone이 없습니다 — 이 지점 페이지에 전화 문의 버튼이 나오지 않습니다(예: phone: \"031-123-4567\")")
      else
        check_phone(r, 8, rel, "phone", d["phone"])
      end

      # 규칙 4: 목록 필드
      r.string(4, rel, "hours", d["hours"], required: false)
      check_list(ctx, rel, "transport", d["transport"], required: false) do |item, label|
        r.string(4, rel, label, item, required: true)
      end
      # 예약 안내 맨 위의 큰 버튼(2026-12-11). 지점의 네이버 예약 첫 화면 — 업체가 둘이면 버튼도 둘
      check_list(ctx, rel, "booking", d["booking"], required: false) do |item, label|
        next r.error(4, rel, "#{label}: 각 항목은 label·url을 가진 맵이어야 합니다(예: - label: \"네이버 예약 바로가기\")") unless item.is_a?(Hash)

        r.unknown_keys(2, rel, item, BOOKING_KEYS, label, example: "link → url")
        r.string(4, rel, "#{label}.label", item["label"], required: true)
        url = r.string(13, rel, "#{label}.url", item["url"], required: true)
        check_booking_url(r, rel, "#{label}.url", url.strip) if url
      end
      # 예약 안내 카드. price는 선택(2026-12-11: 시간당 요금은 싣지 않음), booking_url이 있으면 카드가 그 예약 상품으로 가는 링크
      check_list(ctx, rel, "plans", d["plans"], required: true) do |item, label|
        next r.error(4, rel, "#{label}: 각 항목은 name을 가진 맵이어야 합니다(price·note·booking_url은 선택)") unless item.is_a?(Hash)

        r.unknown_keys(2, rel, item, PLAN_KEYS, label, example: "prise → price")
        r.string(4, rel, "#{label}.name", item["name"], required: true)
        r.string(4, rel, "#{label}.price", item["price"], required: false)
        r.string(4, rel, "#{label}.note", item["note"], required: false)
        url = r.string(13, rel, "#{label}.booking_url", item["booking_url"], required: false)
        check_booking_url(r, rel, "#{label}.booking_url", url.strip) if url
      end
      check_list(ctx, rel, "facilities", d["facilities"], required: false) do |item, label|
        next r.error(4, rel, "#{label}: 각 항목은 label을 가진 맵이어야 합니다") unless item.is_a?(Hash)

        r.unknown_keys(2, rel, item, FACILITY_KEYS, label)
        r.string(4, rel, "#{label}.label", item["label"], required: true)
        r.string(4, rel, "#{label}.icon", item["icon"], required: false)
      end
      check_list(ctx, rel, "gallery", d["gallery"], required: true) do |item, label|
        next r.error(4, rel, "#{label}: 각 항목은 src·alt를 가진 맵이어야 합니다(label은 선택)") unless item.is_a?(Hash)

        r.unknown_keys(2, rel, item, GALLERY_KEYS, label)
        check_image(ctx, 5, rel, "#{label}.src", item["src"], IMAGE_EXTS, required: true)
        r.string(4, rel, "#{label}.alt", item["alt"], required: true)
        # 사진 위 작은 표시(예: "참고 사진"). 화면 글자와 사진 설명(alt) 끝에 함께 붙는다 — alt에 따로 쓰지 않는다
        check_short_label(r, 4, rel, "#{label}.label", item["label"], GALLERY_LABEL_MAX, required: false)
      end

      # 규칙 9: 본문은 순수 Markdown만
      check_markdown_body(ctx, rel, b[:body])
    end

    # 목록 필드: 필수면 1개 이상. 각 항목을 블록에 넘김
    def self.check_list(ctx, rel, key, value, required:)
      r = ctx[:report]
      if value.is_a?(String) && value.strip.empty? && !required
        # 선택 목록에 빈 문자열·공백만 넣으면 템플릿이 글자 수를 목록 길이로 세어 빈 항목이 화면에 보인다(2026-12-10)
        r.error(4, rel, "#{key}: 값이 비어 있습니다 — 쓰지 않으려면 줄을 통째로 지우거나 #{key}: []로 쓰세요")
        return
      end
      if value.nil? || (value.is_a?(String) && value.strip.empty?) || (value.is_a?(Array) && value.empty?)
        r.error(4, rel, "#{key}: 1개 이상 있어야 합니다(필수 목록)") if required
        return
      end
      unless value.is_a?(Array)
        r.error(4, rel, "#{key}: 목록(- 로 시작하는 항목들)이어야 하는데 #{describe_type(value)}입니다")
        return
      end
      value.each_with_index { |item, i| yield item, "#{key}[#{i + 1}]" }
    end

    # 짧은 이름표(주소 이름·사진 표시). 한 줄, max자 이하
    def self.check_short_label(r, rule, where, key, value, max, required:)
      text = r.string(rule, where, key, value, required: required)
      return unless text

      text = text.strip
      if text.match?(/[\r\n]/)
        r.error(rule, where, "#{key}: 한 줄로 쓰세요(줄바꿈 없이) — 현재 #{text.inspect}")
      elsif text.length > max
        r.error(rule, where, "#{key}: #{max}자 이하로 짧게 쓰세요(예: \"참고 사진\", \"1지점\") — 현재 #{text.length}자 #{text.inspect}")
      end
    end

    # 전화번호(지점 phone·site.yml phone 공통): 숫자·하이픈·공백·+만, 숫자 1개 이상
    def self.check_phone(r, rule, where, key, value)
      phone = r.string(rule, where, key, value, required: false)
      return unless phone && !phone.strip.match?(PHONE_RE)

      r.error(rule, where, "#{key}은 숫자·하이픈·공백·+만 쓸 수 있고 숫자가 1개 이상 있어야 합니다 — 현재 #{phone.inspect} (예: \"031-123-4567\")")
    end

    # 규칙 13: 네이버 예약 주소 — https://booking.naver.com/booking/… (브라우저 주소창에서 복사한 그대로)
    def self.check_booking_url(r, where, key, url)
      hint = "네이버 예약 페이지를 열고 브라우저 주소창의 주소를 그대로 붙여 넣으세요(예: https://booking.naver.com/booking/10/bizes/821041)"
      if url.match?(/[\s"'<>]/) || !url.ascii_only?
        r.error(13, where, "#{key}에 공백·따옴표·<·>나 한글 등 영문 외 문자가 있습니다 — #{hint}")
        return
      end
      begin
        u = URI.parse(url)
      rescue URI::Error
        r.error(13, where, "#{key} 값을 주소로 읽을 수 없습니다 — #{hint}")
        return
      end
      ok = u.scheme == "https" && BOOKING_HOSTS.include?(u.host.to_s.downcase) && u.path.to_s.start_with?("/booking/") &&
           u.path.to_s.length > "/booking/".length && u.userinfo.nil?
      return if ok

      r.error(13, where, "#{key} 값은 https://booking.naver.com/booking/… 형식의 네이버 예약 주소여야 합니다 — 현재 #{url.inspect}. #{hint}")
    end

    def self.check_image(ctx, rule, where, key, value, exts, required:)
      r = ctx[:report]
      path = r.string(rule, where, key, value, required: required)
      return unless path

      path = path.strip
      unless path.start_with?(IMAGE_PREFIX) && !path.include?("..") && !path.include?("\\")
        r.error(rule, where, "#{key}: 이미지 경로는 #{IMAGE_PREFIX}로 시작해야 합니다 — 현재 #{path.inspect}")
        return
      end
      ext = File.extname(path)
      unless exts.include?(ext)
        r.error(rule, where, "#{key}: 확장자는 #{exts.join(' ')} 중 하나여야 합니다(소문자) — 현재 #{path.inspect}")
        return
      end
      rel = path.delete_prefix("/")
      return if ctx[:static][rel]

      near = ctx[:static].keys.find { |p| p.casecmp?(rel) }
      hint = near ? " — 대소문자가 다른 파일 /#{near}이 있습니다(대소문자까지 정확히 맞추세요)" : ""
      r.error(rule, where, "#{key}: 파일이 없습니다 #{path.inspect}#{hint}")
    end

    def self.check_map_url(ctx, rel, value, key: "map_url")
      r = ctx[:report]
      url = r.string(6, rel, key, value, required: false)
      return unless url

      url = url.strip
      hint = "브라우저 주소창에서 복사한 %로 인코딩된 주소를 그대로 붙여 넣으세요"
      if url.match?(/[\s"'<>]/) || !url.ascii_only?
        r.error(6, rel, "#{key}에 공백·따옴표·<·>나 한글 등 영문 외 문자가 있습니다 — #{hint}")
        return
      end
      begin
        u = URI.parse(url)
      rescue URI::Error
        r.error(6, rel, "#{key}을 주소로 읽을 수 없습니다 — #{hint}")
        return
      end
      ok = u.scheme == "https" && MAP_HOSTS.include?(u.host.to_s.downcase) && u.path.to_s.length > 1 && u.userinfo.nil?
      return if ok

      r.error(6, rel, "#{key}은 https://map.naver.com/… 또는 https://naver.me/… 형식의 네이버 지도 주소여야 합니다(허용 호스트: #{MAP_HOSTS.join(', ')}) — #{hint}")
    end

    # 규칙 6: map_latlng(선택) = [위도, 경도] 따옴표 없는 숫자 2개, 한국 범위(위도 33~39, 경도 124~132).
    # 비어 있으면(키 없음·nil·공백 문자열) "없음"으로 통과 — 그 지점은 지도 상자 없이 버튼만.
    def self.check_map_latlng(ctx, rel, value)
      return if value.nil? || (value.is_a?(String) && value.strip.empty?)

      r = ctx[:report]
      ex = "예: map_latlng: [37.3636107, 126.9405996]"
      unless value.is_a?(Array) && value.size == 2
        r.error(6, rel, "map_latlng는 [위도, 경도] 숫자 2개여야 합니다(#{ex}) — 현재 #{value.inspect}(#{describe_type(value)})")
        return
      end
      lat, lng = value
      unless [lat, lng].all? { |n| (n.is_a?(Integer) || n.is_a?(Float)) && n.to_f.finite? }
        r.error(6, rel, "map_latlng의 위도·경도는 따옴표 없는 숫자여야 합니다(#{ex}) — 현재 #{value.inspect}")
        return
      end
      unless lat.between?(33, 39) && lng.between?(124, 132)
        r.error(6, rel, "map_latlng가 한국 밖 좌표입니다(위도 33~39, 경도 124~132). 위도·경도 순서가 바뀌지 않았는지 확인하세요(#{ex}) — 현재 #{value.inspect}")
      end
    end

    def self.gfm_strikethrough?(el)
      el.type == :html_element && el.value == "del" && el.options[:category] == :span &&
        !el.options.key?(:content_model) && !el.options.key?(:is_closed)
    end

    # 규칙 9: kramdown AST 기반. 원시 HTML, {::nomarkdown}, {::comment}, IAL·ALD({:), 숫자 엔티티(&#), {::options 금지
    def self.check_markdown_body(ctx, rel, body)
      r = ctx[:report]
      site = ctx[:site]
      found = []
      opts = Jekyll::Utils.symbolize_hash_keys(site.config["kramdown"] || {})
      opts[:input] = (opts[:input] || "GFM").to_s
      # Kramdown::Document.new와 같은 경로(Options.merge → Parser.parse)로 파싱하되, ALD 정의를 보려고 파서 인스턴스를 직접 쓴다.
      # 실측(kramdown 2.6.1 + GFM): ALD 정의({:ref: .cls})와 붙을 블록이 없는 블록 IAL은 파싱이 끝나면 AST에서
      # 사라진다(:eob 노드가 남지 않음). ALD는 파서의 @alds에만 남으므로 그것으로 판정한다.
      begin
        merged = Kramdown::Options.merge(opts)
        parser_class = Kramdown::Parser.const_get(Kramdown::Utils.camelize(merged[:input]))
        parser = parser_class.send(:new, body, merged)
        # {::options}은 블록이면 빈 :eob, 글 안이면 아무 노드도 남기지 않고 파서 설정만 바꾼다(kramdown 2.6.1
        # handle_extension). 그래서 문자열 비교 대신, 파서가 실제로 그 확장을 처리할 때를 잡는다.
        # 코드 스팬(`{::options}`)·코드 블록 안의 글자는 확장으로 처리되지 않으므로 걸리지 않는다.
        options_ext = []
        parser.define_singleton_method(:handle_extension) do |name, *args|
          options_ext << name if name == "options"
          super(name, *args)
        end
        parser.parse
        found << "{::options}" unless options_ext.empty?
        root = parser.root
        alds = parser.instance_variable_get(:@alds)
      rescue StandardError => e
        r.error(9, rel, "본문을 Markdown으로 읽지 못했습니다(#{e.class}: #{e.message})")
        return
      end
      found << "속성 정의 {:이름: … }" if alds.is_a?(Hash) && !alds.empty?
      table_cols = []
      walk = lambda do |el|
        case el.type
        when :table
          # 칸이 많으면 320px 화면에서 가로 스크롤이 생김: 11칸 경고, 12칸 이상 실패(사용자 결정 2026-12-08).
          # 칸 수는 가장 긴 줄(:tr의 :td 수) 기준. 코드 블록 안의 표 모양 글자는 :codeblock 한 덩어리라 세지 않음
          rows = []
          collect_rows = ->(n) { n.type == :tr ? rows << n : n.children.each { |c| collect_rows.call(c) } }
          collect_rows.call(el)
          table_cols << rows.map { |tr| tr.children.count { |c| c.type == :td } }.max.to_i
        when :html_element, :xml_comment, :xml_pi
          # GFM 취소선(~~x~~)은 파서가 만든 del 노드(:content_model·:is_closed 옵션 없음)라 허용하고 안쪽을 계속 본다.
          # 원시 HTML <del>은 HTML 파서가 :content_model·:is_closed를 붙이므로 여기서 걸린다(T3 실측, kramdown 2.6.1 + GFM).
          unless gfm_strikethrough?(el)
            found << "HTML 태그·주석(#{el.type == :html_element ? "<#{el.value}>" : '<!-- -->'})"
            next # 태그 안쪽(스크립트 내용 등)은 더 보지 않음
          end
        when :raw
          found << "{::nomarkdown}"
        when :comment
          # {::comment}은 내용을 이스케이프 없이 <!-- … -->로 출력하므로(--> 로 닫고 HTML 삽입 가능) 금지
          found << "{::comment}"
        when :eob
          found << "속성 정의 {: … }" if %i[ald ial].include?(el.value)
        when :entity
          found << "숫자 엔티티 #{el.options[:original]}" if el.options[:original].to_s.start_with?("&#")
        end
        found << "속성 지정 {: … }" if el.options[:ial]
        el.children.each { |c| walk.call(c) }
      end
      walk.call(root)
      too_wide = table_cols.select { |n| n >= FAIL_TABLE_COLS }
      unless too_wide.empty?
        r.error(9, rel, "본문 표의 칸이 너무 많습니다(#{too_wide.join(', ')}칸) — #{FAIL_TABLE_COLS}칸 이상인 표는 휴대폰(320px) 화면에서 옆으로 넘치므로 빌드를 멈춥니다. 표를 #{MAX_TABLE_COLS}칸 이하로 나누세요")
      end
      wide = table_cols.select { |n| n > MAX_TABLE_COLS && n < FAIL_TABLE_COLS }
      unless wide.empty?
        r.warn(9, rel, "본문 표의 칸이 너무 많습니다(#{wide.join(', ')}칸) — 휴대폰(320px) 화면에서 옆으로 넘칠 수 있으니 표는 #{MAX_TABLE_COLS}칸 이하로 나누세요")
      end
      return if found.empty?

      r.error(9, rel, "본문에 쓸 수 없는 문법이 있습니다: #{found.uniq.join(', ')} — 순수 Markdown만 쓰세요(HTML 태그, {: … }, &#… 금지)")
    end

    # ── 규칙 7: _data/home.yml ────────────────────────────────
    def self.check_home(ctx)
      site = ctx[:site]
      r = ctx[:report]
      where = "_data/home.yml"
      home = site.data["home"]
      unless home.is_a?(Hash)
        r.error(7, where, home.nil? ? "파일이 없거나 비어 있습니다" : "최상위는 맵(키: 값)이어야 합니다")
        return
      end
      r.unknown_keys(7, where, home, HOME_KEYS)

      hero = home["hero"]
      if hero.is_a?(Hash)
        r.unknown_keys(7, where, hero, HOME_HERO_KEYS, "hero")
        r.string(7, where, "hero.title", hero["title"], required: true)
        r.string(7, where, "hero.cta_label", hero["cta_label"], required: true)
        check_image(ctx, 5, where, "hero.image", hero["image"], IMAGE_EXTS, required: true)
        # 선택: 휴대폰용 작은 사진(가로 800px). 있으면 srcset으로 함께 내보낸다
        check_image(ctx, 5, where, "hero.image_small", hero["image_small"], IMAGE_EXTS, required: false)
      else
        r.error(7, where, "hero는 title·image·cta_label을 가진 맵이어야 합니다 — 현재 #{describe_type(hero)}")
      end

      features = home["features"]
      if !features.is_a?(Array) || features.empty? || features.size > 6
        r.error(7, where, "features는 1~6개 항목의 목록이어야 합니다 — 현재 #{features.is_a?(Array) ? "#{features.size}개" : describe_type(features)}")
      else
        features.each_with_index do |f, i|
          label = "features[#{i + 1}]"
          next r.error(7, where, "#{label}: title·text를 가진 맵이어야 합니다") unless f.is_a?(Hash)

          r.unknown_keys(7, where, f, HOME_FEATURE_KEYS, label)
          r.string(7, where, "#{label}.title", f["title"], required: true)
          r.string(7, where, "#{label}.text", f["text"], required: true)
          r.string(7, where, "#{label}.icon", f["icon"], required: false)
        end
      end

      faq = home["faq"]
      if faq.is_a?(Array)
        faq.each_with_index do |f, i|
          label = "faq[#{i + 1}]"
          next r.error(7, where, "#{label}: q·a를 가진 맵이어야 합니다") unless f.is_a?(Hash)

          r.unknown_keys(7, where, f, HOME_FAQ_KEYS, label)
          r.string(7, where, "#{label}.q", f["q"], required: true)
          r.string(7, where, "#{label}.a", f["a"], required: true)
        end
      elsif !faq.nil?
        r.error(7, where, "faq는 목록이어야 합니다(없애려면 faq 줄을 지우거나 비워 두세요) — 현재 #{describe_type(faq)}")
      end

      bottom = home["bottom_cta"]
      if bottom.is_a?(Hash)
        r.unknown_keys(7, where, bottom, HOME_BOTTOM_KEYS, "bottom_cta")
        r.string(7, where, "bottom_cta.title", bottom["title"], required: true)
        r.string(7, where, "bottom_cta.cta_label", bottom["cta_label"], required: true)
      else
        r.error(7, where, "bottom_cta는 title·cta_label을 가진 맵이어야 합니다 — 현재 #{describe_type(bottom)}")
      end
    end

    # ── 규칙 8: _data/site.yml ────────────────────────────────
    def self.check_site_data(ctx)
      site = ctx[:site]
      r = ctx[:report]
      where = "_data/site.yml"
      data = site.data["site"]
      unless data.is_a?(Hash)
        r.error(8, where, data.nil? ? "파일이 없거나 비어 있습니다" : "최상위는 맵(키: 값)이어야 합니다")
        return
      end
      r.unknown_keys(8, where, data, SITE_KEYS)

      req = data["require_talktalk"]
      unless req.nil? || req == true || req == false
        r.error(8, where, "require_talktalk은 true 또는 false여야 합니다 — 현재 #{req.inspect}")
      end

      url = r.string(8, where, "talktalk_url", data["talktalk_url"], required: false)
      check_talktalk_url(r, where, url.strip) if url
      # require_talktalk: true + production이면 유효 URL(지점 talktalk_url, 없으면 이 파일의 공통 talktalk_url)이 없는
      # 지점마다 실패. 값이 있지만 형식이 틀린 주소는 위 형식 검사가 이미 실패시키므로 여기서는 "비어 있음"만 본다.
      if req == true && Jekyll.env == "production" && blank?(data["talktalk_url"])
        ctx[:talktalk_branches].select { |b| b[:blank] }.each do |b|
          name = b[:title].is_a?(String) && !b[:title].strip.empty? ? "#{b[:title].strip}의 " : ""
          r.error(8, b[:rel], "#{name}톡톡 상담 주소(talktalk_url)가 없습니다 — _data/site.yml이 require_talktalk: true라서 " \
                              "상담 버튼이 없는 지점이 배포되지 않도록 빌드를 멈춥니다. 이 파일에 talktalk_url: \"https://talk.naver.com/…\"을 넣거나 " \
                              "_data/site.yml의 공통 talktalk_url을 채우세요(일부러 뺀 것이면 require_talktalk: false)")
        end
      end

      { "analytics" => ANALYTICS_KEYS, "business" => BUSINESS_KEYS }.each do |key, keys|
        v = data[key]
        next if v.nil? || (v.is_a?(String) && blank?(v)) # 선택 항목: 빈 값 = 없음

        unless v.is_a?(Hash)
          r.error(8, where, "#{key}는 맵(하위 항목: #{keys.join(', ')})이어야 합니다 — 현재 #{describe_type(v)}")
          next
        end
        r.unknown_keys(8, where, v, keys, key)
        keys.each { |k| r.string(8, where, "#{key}.#{k}", v[k], required: false) }
      end
      analytics = data["analytics"].is_a?(Hash) ? data["analytics"] : {}
      ga = analytics["ga4_id"]
      if ga.is_a?(String) && !ga.strip.empty? && !ga.strip.match?(/\AG-[A-Z0-9]+\z/)
        r.error(8, where, "analytics.ga4_id 형식이 틀렸습니다(G-로 시작하는 영문 대문자·숫자, 예: G-AB12CD34EF) — 현재 #{ga.inspect}")
      end
      wcs = analytics["naver_wcs_id"]
      if wcs.is_a?(String) && !wcs.strip.empty? && !wcs.strip.match?(/\A[A-Za-z0-9_]+\z/)
        r.error(8, where, "analytics.naver_wcs_id 형식이 틀렸습니다(영문·숫자·_만, 예: s_1a2b3c4d) — 현재 #{wcs.inspect}")
      end

      # 네이버 지도 API Client ID(선택, 2026-12-09 사용자 결정). 비어 있으면 지도 없음(버튼만)
      mid = r.string(8, where, "naver_maps_client_id", data["naver_maps_client_id"], required: false)
      if mid && !mid.strip.match?(/\A[A-Za-z0-9_-]{1,64}\z/)
        r.error(8, where, "naver_maps_client_id 형식이 틀렸습니다(네이버 클라우드 콘솔의 Client ID를 그대로 — 영문·숫자·_·- 1~64자) — 현재 #{mid.inspect}")
      end

      check_phone(r, 8, where, "phone", data["phone"])

      check_talktalk_icon(ctx, where, data)
    end

    def self.check_talktalk_url(r, where, url)
      msg = "talktalk_url은 네이버가 준 상담 링크(https://talk.naver.com/…)를 그대로 붙여 넣어야 합니다"
      if url.match?(/[\s"'<>]/)
        r.error(8, where, "#{msg} — 공백·따옴표·<·>가 들어 있습니다")
        return
      end
      begin
        u = URI.parse(url)
      rescue URI::Error
        r.error(8, where, "#{msg} — 주소로 읽을 수 없습니다: #{url.inspect}")
        return
      end
      return if u.scheme == "https" && u.host == "talk.naver.com" && u.path.to_s.length > 1

      r.error(8, where, "#{msg} — 현재 #{url.inspect}")
    end

    def self.check_talktalk_icon(ctx, where, data)
      r = ctx[:report]
      icon_file = false
      raw = data["talktalk_icon"]
      icon = r.string(8, where, "talktalk_icon", raw, required: false)
      if icon.nil? && blank?(raw)
        r.warn(8, where, "talktalk_icon이 비어 있습니다 — 공식 아이콘 대신 임시 \"톡톡\" 버튼이 표시됩니다")
      elsif icon
        path = icon.strip
        path = "/#{path}" unless path.start_with?("/")
        if !path.start_with?(IMAGE_PREFIX) || !IMAGE_EXTS.include?(File.extname(path)) || path.include?("|") || path.include?("..")
          r.error(8, where, "talktalk_icon은 #{IMAGE_PREFIX} 아래의 #{IMAGE_EXTS.join(' ')} 파일 경로여야 합니다 — 현재 #{icon.inspect}")
        elsif ctx[:static][path.delete_prefix('/')]
          icon_file = true
        else
          r.warn(8, where, "talktalk_icon 파일 #{path}이 없습니다 — 공식 아이콘 대신 임시 \"톡톡\" 버튼이 표시됩니다")
        end
      end

      size = data["talktalk_icon_size"]
      # "없음"은 키 없음·nil·공백 문자열만. []·{}는 값이 있는 것으로 보고 형식 검사에서 실패(스펙 §5 to_s.strip 기준)
      if size.nil? || (size.is_a?(String) && size.strip.empty?)
        r.error(8, where, "talktalk_icon_size가 없습니다 — 아이콘 파일이 있으면 [가로, 세로] 크기가 필요합니다(예: [56, 56])") if icon_file
      elsif !(size.is_a?(Array) && size.size == 2 && size.all? { |n| n.is_a?(Integer) && n.positive? })
        r.error(8, where, "talktalk_icon_size는 양의 정수 2개 [가로, 세로]여야 합니다(예: [56, 56]) — 현재 #{size.inspect}")
      end
    end

    # ── 규칙 10: 정적 파일 ────────────────────────────────────
    def self.check_static_files(ctx)
      site = ctx[:site]
      r = ctx[:report]
      REQUIRED_STATIC.each do |p|
        r.error(10, p, "필수 파일이 없습니다") unless ctx[:static][p]
      end
      unlinked = ctx[:unlinked] || []
      site.static_files.each do |f|
        rel = f.relative_path.to_s.tr("\\", "/").delete_prefix("/")
        if rel.start_with?("assets/images/")
          size = File.size(f.path)
          kb = (size / 1024.0).round
          if size > IMAGE_MAX_BYTES
            r.error(10, rel, "이미지가 너무 큽니다(#{kb}KB) — 500KB 이하로 줄이세요(권장: 가로 1600px 이하, 300KB 이하)")
          elsif size > IMAGE_WARN_BYTES
            r.warn(10, rel, "이미지가 큽니다(#{kb}KB) — 300KB 이하를 권장합니다")
          end
        end
        next unless File.extname(rel).casecmp?(".html")
        next if rel.start_with?("#{BRANCH_DIR}/") # 규칙 1에서 보고
        next if matches_unlinked?(rel, unlinked)

        r.error(10, rel, "front matter가 없는 HTML 파일입니다 — 페이지라면 맨 위에 front matter(title·description)를 넣으세요(검색 엔진 확인 파일이면 _config.yml unlinked_html 이름 규칙에 맞추세요)")
      end
    end

    # ── 규칙 14: 옮긴 주소 안내 페이지 (redirects/) ───────────────────
    # 페이지 주소를 바꾸면 옛 주소로 들어온 사람을 새 주소로 보내는 작은 페이지를 redirects/에 둔다(2026-12-11).
    # _config.yml defaults가 이 폴더에 layout: redirect, sitemap: false를 준다. 각 파일은
    #   permalink(옛 주소, /로 시작하고 /로 끝남), redirect_to(새 주소, 사이트 안의 다른 페이지), title, description
    # 이 있어야 한다. 새 주소가 없는 페이지면 빌드를 멈춘다(옛 주소로 온 사람이 404를 보지 않게).
    def self.check_redirects(ctx)
      site = ctx[:site]
      r = ctx[:report]
      rel_of = ->(item) { item.relative_path.to_s.tr("\\", "/").delete_prefix("/") }
      docs = site.collections.values.flat_map(&:docs).select(&:write?)
      redirects, others = site.pages.partition { |pg| rel_of.call(pg).start_with?(REDIRECT_DIR) }
      targets = (others.map(&:url) + docs.map(&:url)).to_h { |u| [u, true] }

      site.pages.each do |pg|
        rel = rel_of.call(pg)
        next if rel.start_with?(REDIRECT_DIR) || pg.data["layout"] != "redirect"

        r.error(14, rel, "layout: redirect는 #{REDIRECT_DIR} 폴더 안의 파일만 쓸 수 있습니다")
      end

      seen = Hash.new { |h, k| h[k] = [] }
      redirects.each do |pg|
        rel = rel_of.call(pg)
        d = pg.data
        unless File.extname(rel) == ".html"
          r.error(14, rel, "#{REDIRECT_DIR} 폴더에는 .html 파일만 둡니다(예: #{REDIRECT_DIR}old-page.html)")
          next
        end
        r.error(14, rel, "layout이 redirect가 아닙니다 — _config.yml defaults의 #{REDIRECT_DIR} 설정을 확인하세요") unless d["layout"] == "redirect"
        r.error(14, rel, "sitemap: false여야 합니다 — 옛 주소가 검색 사이트 지도(sitemap.xml)에 올라가지 않게") unless d["sitemap"] == false
        r.string(14, rel, "title", d["title"], required: true)
        r.string(14, rel, "description", d["description"], required: true)

        from = r.string(14, rel, "permalink", d["permalink"], required: true)
        if from
          from = from.strip
          if !from.match?(%r{\A/[a-z0-9][a-z0-9\-/]*/\z}) || from.include?("//")
            r.error(14, rel, "permalink는 옛 주소를 /로 시작하고 /로 끝나게 쓰세요(영문 소문자·숫자·하이픈) — 현재 #{from.inspect} (예: /old-page/)")
          elsif targets[from]
            r.error(14, rel, "permalink #{from}는 지금 있는 페이지의 주소입니다 — 옮기기 전의 옛 주소를 쓰세요")
          else
            seen[from] << rel
          end
        end

        to = r.string(14, rel, "redirect_to", d["redirect_to"], required: true)
        next unless to

        to = to.strip
        if !to.match?(%r{\A/[A-Za-z0-9\-_/.]*\z}) || to.start_with?("//")
          r.error(14, rel, "redirect_to는 사이트 안의 새 주소를 /로 시작하게 쓰세요 — 현재 #{to.inspect} (예: /hwaseong-byeongjeom-reading-room/)")
        elsif !targets[to]
          r.error(14, rel, "redirect_to #{to}에 해당하는 페이지가 없습니다 — 새 주소를 확인하세요(끝의 / 포함)")
        end
      end
      seen.each do |from, rels|
        next if rels.size < 2

        r.error(14, rels.join(", "), "같은 옛 주소 #{from}를 여러 파일이 씁니다 — 하나만 남기세요")
      end
    end

    # ── 규칙 12: 렌더링된 지점 본문의 링크 (:post_render) ─────────────
    # 렌더링된 본문(doc.content, 레이아웃 적용 전)의 href·src 값을 브라우저처럼 엔티티를 풀고
    # 공백·제어문자를 지운 뒤, 허용 접두어로 시작하는지 본다(허용 목록 방식).
    # 엔티티 표: 숫자 참조 전부 + 아래 이름 + kramdown의 이름 표. 표에 없는 이름은 풀지 않고 남기는데,
    # 허용 접두어에는 &가 없으므로 남은 엔티티는 "허용 안 됨"으로 판정된다(놓치지 않고 실패하는 쪽).
    # (실측, kramdown 2.6.1: [a](jav&#x09;ascript:x)는 href="jav&#x09;ascript:x"로 엔티티를 그대로 출력 →
    #  브라우저가 풀면 javascript:가 되므로 반드시 풀어서 판정해야 한다)
    LINK_ALLOWED_PREFIXES = %w[http: https: mailto: tel: / #].freeze
    EXTRA_ENTITIES = {
      "amp" => "&", "lt" => "<", "gt" => ">", "quot" => "\"", "apos" => "'", "colon" => ":",
      "Tab" => "\t", "NewLine" => "\n", "sol" => "/", "num" => "#", "period" => ".", "commat" => "@",
      "lpar" => "(", "rpar" => ")", "semi" => ";", "excl" => "!", "quest" => "?", "equals" => "=",
      "percnt" => "%", "plus" => "+", "comma" => ",", "nbsp" => "\u{00A0}", "Hat" => "^", "lowbar" => "_",
    }.freeze
    ENTITY_RE = /&(?:#[xX]([0-9a-fA-F]+);?|#([0-9]+);?|([A-Za-z][A-Za-z0-9]*);)/.freeze
    # 속성은 태그 안에서만 찾는다(본문 글자 "&lt;img src=x&gt;"나 코드 안의 "href=" 같은 텍스트를 링크로 오인하지 않게 —
    # kramdown은 텍스트·코드의 <를 &lt;로 출력하므로 실제 태그만 <로 시작한다. T5 이스케이프 테스트에서 실측한 오탐)
    TAG_RE = /<[A-Za-z][^\s>\/]*((?:\s+[^\s"'>\/=]+(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s"'=<>`]+))?)*)\s*\/?>/.freeze
    ATTR_RE = /([^\s"'>\/=]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+)))?/.freeze

    # 태그의 속성을 앞에서부터 차례로 읽는다(다른 속성 값 안의 "href=" 글자를 속성으로 오인하지 않음)
    def self.each_url_attr(html)
      html.scan(TAG_RE) do |(attrs)|
        attrs.to_s.scan(ATTR_RE) do |name, dq, sq, bare|
          yield name, (dq || sq || bare || "") if %w[href src].include?(name.downcase)
        end
      end
    end

    def self.url_attrs(html)
      out = []
      each_url_attr(html) { |n, v| out << [n.downcase, v] }
      out
    end

    def self.code_point_to_s(cp)
      cp = 0xFFFD if cp.zero? || cp > 0x10FFFF || (0xD800..0xDFFF).cover?(cp)
      [cp].pack("U")
    end

    def self.named_entity(name)
      return EXTRA_ENTITIES[name] if EXTRA_ENTITIES.key?(name)

      ent = begin
        Kramdown::Utils::Entities.entity(name)
      rescue StandardError
        nil
      end
      ent && ent.code_point.is_a?(Integer) ? code_point_to_s(ent.code_point) : nil
    end

    # HTML 엔티티를 한 번 풀고(이중으로 풀지 않음 — 브라우저와 같음) 공백·제어문자를 모두 지운다
    def self.normalize_link(value)
      decode_entities(value).gsub(/[\p{Cc}\p{Space}\u{200B}-\u{200D}\u{FEFF}]/, "")
    end

    # HTML 엔티티를 한 번 푼다(숫자 참조 전부 + 이름 표). 표에 없는 이름은 그대로 남긴다
    def self.decode_entities(value)
      value.to_s.gsub(ENTITY_RE) do |m|
        if Regexp.last_match(1)
          code_point_to_s(Regexp.last_match(1).to_i(16))
        elsif Regexp.last_match(2)
          code_point_to_s(Regexp.last_match(2).to_i)
        else
          named_entity(Regexp.last_match(3)) || m
        end
      end
    end

    def self.allowed_link?(value)
      v = normalize_link(value).downcase
      # "//host"와 "/\host"(브라우저는 \를 /로 봄)는 /로 시작해도 다른 사이트로 가는 주소라 허용하지 않는다
      return false if v.match?(%r{\A/[/\\]})

      LINK_ALLOWED_PREFIXES.any? { |p| v.start_with?(p) }
    end

    # 자체 검사 실패 메시지용: 화면에 안 보이는 글자(제어·서식·공백 문자, 일반 공백 제외)를 \u{…}로 드러낸다
    def self.visible_inspect(str)
      str.inspect.gsub(/[\p{Cf}\p{Z}&&[^ ]]/) { |c| format("\\u{%X}", c.ord) }
    end

    # 빌드마다 실행하는 자체 검사 (규칙 12의 엔티티·제어문자 처리 함수: 예시 입력 → 기대 출력)
    def self.link_self_test!
      normalize_vectors = {
        "jav&#x09;ascript:x" => "javascript:x",
        "jav&#X9;ascript:x" => "javascript:x",
        "&#106;avascript:x" => "javascript:x",
        "&#0000106avascript:x" => "javascript:x",
        "javascript&colon;x" => "javascript:x",
        "java&Tab;script:x" => "javascript:x",
        "java&NewLine;script:x" => "javascript:x",
        " java\nscript:x " => "javascript:x",
        "java\u0000script:x" => "javascript:x",
        "java\u{200B}script:x" => "javascript:x",
        "java\u{200D}script:x" => "javascript:x",
        "\u{FEFF}javascript:x" => "javascript:x",
        "java&#x200B;script:x" => "javascript:x",
        "java&nbsp;script:x" => "javascript:x",
        "https://x.com/?a=1&amp;b=2" => "https://x.com/?a=1&b=2",
        "&amp;#106;" => "&#106;",
        "&#0;" => "\u{FFFD}",
        "&unknownentity;x" => "&unknownentity;x",
        "/assets/a b.png" => "/assets/ab.png",
      }
      allowed_vectors = {
        "https://x.com" => true, "HTTP://x.com" => true, "mailto:a@b.com" => true, "tel:0311234567" => true,
        "/gunpo/" => true, "#top" => true, "&#47;gunpo/" => true, " https://x.com" => true,
        "javascript:alert(1)" => false, "jav&#x09;ascript:x" => false, "JaVaScRiPt:x" => false,
        "javascript&colon;x" => false, "data:text/html,x" => false, "vbscript:x" => false,
        "" => false, "gunpo/" => false, "&unknownentity;https://x" => false,
        "//x.com" => false, "/\\x.com" => false, "&#47;&#47;x.com" => false, "/ /x.com" => false,
        "/&#92;x.com" => false,
      }
      attr_vectors = {
        "<p>글자 &lt;img src=x&gt; 와 <code>href=y</code></p>" => [],
        "<a href=\"javascript:x\" title=\"t src=y\">a</a>" => [%w[href javascript:x]],
        "<img src=\"/a.png\" alt=\"x href=z\" />" => [%w[src /a.png]],
        "<a HREF='#t'>a</a><a href=/b>b</a>" => [%w[href #t], %w[href /b]],
      }
      bad = (normalize_vectors.reject { |i, exp| normalize_link(i) == exp }.keys +
             allowed_vectors.reject { |i, exp| allowed_link?(i) == exp }.keys +
             attr_vectors.reject { |i, exp| url_attrs(i) == exp }.keys).map { |i| visible_inspect(i) }
      return if bad.empty?

      raise Jekyll::Errors::FatalException, "검증 플러그인 자체 검사 실패(규칙 12 링크 정규화·속성 추출): #{bad.join(', ')}"
    end

    def self.check_rendered_links(site, r)
      coll = site.collections["branches"]
      (coll ? coll.docs : []).each do |doc|
        # 증분 빌드(--incremental)에서 이번에 렌더링하지 않은(바뀌지 않은) 지점은 content가 렌더링 전 원문이라 건너뛴다.
        # 바뀌지 않았으므로 이전 빌드에서 이미 이 검사를 통과한 본문이다. 일반 빌드에서는 모든 지점이 렌더링된다.
        next if doc.output.nil?

        rel = doc.relative_path.to_s.tr("\\", "/").delete_prefix("/")
        each_url_attr(doc.content.to_s) do |attr, value|
          next if allowed_link?(value)

          shown = normalize_link(value)
          shown = "#{shown[0, 60]}…" if shown.length > 60
          r.error(12, rel, "본문 링크·이미지 주소 \"#{shown}\"(#{attr.downcase})는 쓸 수 없습니다 — http:, https:, mailto:, tel:, /, # 로 시작하는 주소만 쓰세요(javascript: 등 금지, 사이트 안 주소는 /로 시작하되 //로 시작하면 다른 사이트 주소라 안 됨 — 다른 사이트는 https://로 쓰세요)")
        end
      end
    end

    # ── 규칙 11: 메타 존재·중복 (:post_render) ─────────────────────
    # 출력 확장자가 .html인 페이지·문서(404 포함)의 최종 HTML <head>에서 <title>과 <meta name="description">을 모아
    # 빠졌거나, 비었거나, 한 페이지에 여러 개거나, 다른 페이지와 같으면 실패한다.
    # 집계는 이 함수의 지역 변수로만 한다(jekyll serve 재빌드 때 이전 빌드 값이 누적되지 않게).
    # front matter 없는 .html(google*.html 등)은 페이지가 아니라 정적 파일이라 대상이 아니다.
    HEAD_RE = %r{<head[\s>].*?</head\s*>}im.freeze
    TITLE_RE = %r{<title(?:\s[^>]*)?>(.*?)</title\s*>}im.freeze
    META_TAG_RE = /<meta\b[^>]*>/i.freeze

    # 비교용 값: 엔티티를 풀고(&amp;와 &를 같은 값으로 봄) 공백을 하나로 모은다
    def self.meta_text(value)
      decode_entities(value).gsub(/[\p{Space}\u{00A0}]+/, " ").strip
    end

    # 최종 HTML의 <head>에서 title 목록과 description 목록을 뽑는다 (본문의 SVG <title> 등은 보지 않음)
    def self.head_meta(html)
      head = html.to_s[HEAD_RE] || ""
      titles = head.scan(TITLE_RE).map { |(t)| meta_text(t) }
      descs = []
      head.scan(META_TAG_RE) do |tag|
        attrs = {}
        tag.sub(/\A<meta/i, "").scan(ATTR_RE) do |name, dq, sq, bare|
          attrs[name.downcase] ||= (dq || sq || bare || "")
        end
        descs << meta_text(attrs["content"]) if attrs["name"].to_s.strip.casecmp?("description")
      end
      [titles, descs]
    end

    # 검사할 최종 HTML. 증분 빌드(--incremental)에서는 바뀌지 않은 페이지를 렌더링하지 않아 output이 nil이므로,
    # 그때는 이전 빌드가 써 둔 출력 파일(바뀌지 않았으니 이번에 쓸 내용과 같음)을 읽어 중복 비교에 포함한다.
    # 출력 파일도 없으면 nil(검사 대상에서 뺌). 일반 빌드에서는 모든 페이지가 렌더링되어 항상 output을 쓴다.
    def self.rendered_html(site, item)
      return item.output unless item.output.nil?

      path = item.destination(site.dest)
      File.file?(path) ? File.read(path, encoding: "utf-8") : nil
    end

    def self.check_meta(site, r)
      items = site.pages.select { |p| p.output_ext == ".html" } +
              site.documents.select { |d| d.write? && d.output_ext == ".html" }
      seen = { "title" => Hash.new { |h, k| h[k] = [] }, "description" => Hash.new { |h, k| h[k] = [] } }
      items.each do |item|
        where = "#{item.url} (#{item.relative_path.to_s.tr('\\', '/').delete_prefix('/')})"
        html = rendered_html(site, item)
        next if html.nil? # 이번 빌드에서 렌더링하지 않았고 이전 출력 파일도 없음(검사할 HTML이 없음)

        titles, descs = head_meta(html)
        { "title" => [titles, "<title>"], "description" => [descs, "<meta name=\"description\">"] }.each do |key, (vals, tag)|
          if vals.empty?
            r.error(11, where, "#{tag}이(가) 없습니다 — 페이지마다 제목(title)과 설명(description)이 있어야 합니다")
          elsif vals.size > 1
            r.error(11, where, "#{tag}이(가) #{vals.size}개 있습니다 — 한 페이지에 하나만 있어야 합니다")
          elsif vals.first.empty?
            r.error(11, where, "#{tag} 값이 비어 있습니다 — front matter의 #{key} 값을 채우세요")
          else
            seen[key][vals.first] << where
          end
        end
      end
      seen.each do |key, by_value|
        by_value.each do |value, wheres|
          next if wheres.size < 2

          shown = value.length > 60 ? "#{value[0, 60]}…" : value
          r.error(11, wheres.join(", "), "#{key} 값이 서로 같습니다(\"#{shown}\") — 페이지마다 다른 #{key} 값을 쓰세요(지점이면 front matter의 #{key} 값을 고치세요. #{key} 값을 적지 않은 페이지에는 사이트 기본값이 들어가 다른 페이지와 같아질 수 있습니다)")
        end
      end
    end

    # :post_render 진입점: 규칙 11·12의 위반을 한 번에 모아 출력한 뒤 빌드를 실패시킨다
    def self.run_post_render(site)
      link_self_test!
      r = Report.new
      check_meta(site, r)            # 규칙 11
      check_rendered_links(site, r)  # 규칙 12
      return if r.errors.empty?

      Jekyll.logger.error "콘텐츠 검증 실패:", "#{r.errors.size}건 — 아래 내용을 고친 뒤 다시 빌드하세요"
      r.errors.each { |e| Jekyll.logger.error "", "- #{e}" }
      raise Jekyll::Errors::FatalException,
            "콘텐츠 검증 실패 #{r.errors.size}건 (위 [규칙 N] 메시지 참고, 규칙 설명: docs/spec/officevalley-site.md §5)"
    end
  end
end

Jekyll::Hooks.register :site, :post_read, priority: :high do |site|
  OfficeValley::ContentValidator.run(site)
end

# 규칙 11·12: 렌더링이 끝난 뒤(파일을 쓰기 전) 메타 존재·중복과 지점 본문의 링크를 검사한다. 실패하면 _site에 쓰지 않는다.
Jekyll::Hooks.register :site, :post_render do |site, _payload|
  OfficeValley::ContentValidator.run_post_render(site)
end
