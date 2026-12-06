source "https://rubygems.org"

gem "jekyll", "~> 4.4"

group :jekyll_plugins do
  gem "jekyll-seo-tag"
  gem "jekyll-sitemap"
end

# Ruby 3.x에는 webrick이 기본 포함되지 않음 (jekyll serve용)
gem "webrick"

# Windows에는 시간대 데이터가 없으므로 gem으로 제공
platforms :windows do
  gem "tzinfo", ">= 1", "< 3"
  gem "tzinfo-data"
end
