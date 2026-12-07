# frozen_string_literal: true

# 지점 페이지의 SEO 날짜 메타 끄기 — 스펙 docs/spec/officevalley-site.md §5 "SEO 메타(지점 페이지)"
#
# 문제: 컬렉션 문서(_branches/*.md)는 front matter에 date가 없어도 Jekyll이 빌드 시각(site.time)을 date로 준다
#   (Jekyll 4.4.1 Document#date: data["date"] ||= site.time). jekyll-seo-tag 2.9.1은 page.date가 있으면
#   og:type을 article로 바꾸고 article:published_time·article:modified_time, JSON-LD datePublished·dateModified를
#   넣는다 — 배포할 때마다 바뀌는 빌드 시각이 "글 게시 시각"처럼 나간다. 지점 페이지는 글이 아니다.
# 처리:
#   - JSON-LD @type은 _config.yml defaults의 seo: { type: WebPage }로 정한다(seo-tag가 공식 지원하는 설정).
#   - 날짜는 설정으로 끌 수 없어(date: null을 줘도 Document#date가 다시 site.time을 채움) seo-tag의 Drop에서
#     branches 컬렉션 문서일 때만 date_published·date_modified를 nil로 돌려준다. 그러면 템플릿이
#     og:type=website를 출력하고 article:*·datePublished·dateModified를 출력하지 않는다.
#   - 문서의 date 자체는 건드리지 않는다(jekyll-sitemap의 <lastmod> 등 다른 출력은 그대로).
#   - 메인·404 등 일반 페이지(page.date 없음)는 원래도 날짜가 없으므로 결과가 같다.
# seo-tag를 올려 이 메서드가 사라지거나 바뀌면 조용히 무시되지 않게 빌드를 멈춘다(버전 확인 후 이 파일을 다시 맞출 것).

require "jekyll-seo-tag"

module OfficeValley
  module SeoUndated
    COLLECTIONS = %w[branches].freeze
    TESTED_VERSION = /\A2\.9\./.freeze

    def date_published
      undated_page? ? nil : super
    end

    def date_modified
      undated_page? ? nil : super
    end

    private

    def undated_page?
      COLLECTIONS.include?(page["collection"].to_s)
    end
  end
end

seo_drop = defined?(Jekyll::SeoTag::Drop) ? Jekyll::SeoTag::Drop : nil
seo_version = defined?(Jekyll::SeoTag::VERSION) ? Jekyll::SeoTag::VERSION.to_s : ""
unless seo_drop && %i[date_published date_modified page].all? { |m| seo_drop.method_defined?(m) || seo_drop.private_method_defined?(m) } &&
       OfficeValley::SeoUndated::TESTED_VERSION.match?(seo_version)
  raise Jekyll::Errors::FatalException,
        "_plugins/seo_undated.rb: jekyll-seo-tag #{seo_version.empty? ? '(버전 모름)' : seo_version}에서 확인하지 않은 구조입니다 — " \
        "2.9.x에 맞춰 만든 날짜 끄기 패치입니다. 새 버전의 drop.rb를 보고 이 파일을 다시 맞추세요"
end
seo_drop.prepend(OfficeValley::SeoUndated)
