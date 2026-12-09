# frozen_string_literal: true

# 휴대폰용 작은 사진 찾기 (2026-12-10, 실사이트 Lighthouse "이미지 전송 개선" 대응)
#
# 사용: {{ "/assets/images/branches/gunpo/01-entrance.webp" | responsive_variant: 600 }}
#   → 같은 폴더에 "01-entrance-600.webp"가 있으면 그 경로, 없으면 빈 문자열.
# 템플릿은 빈 문자열이면 srcset을 넣지 않는다. 그래서 작은 사진을 만들지 않고 사진을 추가해도
# 페이지는 원본만 쓰며 그대로 동작한다(편집 가이드 "사진 바꾸는 순서" 참고).
module OfficeValley
  module ResponsiveVariant
    EXT = /\.(webp|jpe?g|png)\z/i.freeze

    def responsive_variant(src, width)
      return "" unless src.is_a?(String) && src.start_with?("/") && src =~ EXT

      w = width.to_i
      return "" unless w.positive?

      small = src.sub(EXT) { "-#{w}.#{Regexp.last_match(1)}" }
      site = @context.registers[:site]
      path = File.join(site.source, small.delete_prefix("/"))
      File.file?(path) ? small : ""
    end
  end
end

Liquid::Template.register_filter(OfficeValley::ResponsiveVariant)
