source 'https://rubygems.org'

ruby '4.0.10'

# Web server (loaded by main.rb via Bundler.require)
gem 'puma',               '~> 8.0'
gem 'rack',               '~> 3.0'
gem 'rake',               '~> 13.0'
gem 'sinatra',            '~> 4.0'
gem 'rack-attack',        '~> 6.7'
gem 'anthropic',          '~> 2.15', '<= 2.19.0' # screens contact form messages; drop the upper bound once 2.25.0 clears the cooldown (2027-01-05)

# Site build only (loaded by Jekyll, not the web server)
group :jekyll_plugins do
  gem 'jekyll',             '~> 4.3'
  gem 'jekyll-vite'
  gem 'jekyll-feed',        '~> 0.18'
  gem 'jekyll-paginate',    '~> 1.1'
  gem 'jekyll-seo-tag',     '~> 2.9'
  gem 'jekyll-sitemap',     '~> 1.4'
  gem 'kramdown',           '~> 2.4'
  gem 'kramdown-parser-gfm'
  gem 'nokogiri',           '~> 1.16'
  gem 'reverse_markdown',   '~> 3.0', require: false # used by _plugins/markdown_export.rb
end

group :test do
  gem 'minitest',  '~> 6.0'
  gem 'rack-test', '~> 2.3'
end

group :development do
  gem 'debug'
  gem 'dotenv'
  gem 'foreman'
end
