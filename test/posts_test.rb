require_relative 'test_helper'
require 'date'
require 'fileutils'
require 'jekyll'
require 'time'
require 'tmpdir'
require 'yaml'
load File.expand_path('../bin/share-card', __dir__) unless defined?(ShareCard)

# Checks on the post sources in _posts/, so a post is checked in the PR that
# adds it. CI builds without --future, so a scheduled post isn't in _site/,
# and site_test.rb doesn't see it until the day it publishes. The writing
# habits a test can't judge are in CLAUDE.md's "Blog Posts" section.
class PostsTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)
  AUTHOR_IDS = YAML.load_file(File.join(ROOT, '_data/people.yml')).map { |person| person['id'] }.compact
  # seo-tag makes the excerpt the meta description (or `description`, if a
  # post sets one), and search results cut it off at about this many characters
  DESCRIPTION_LIMIT = 160
  # 18 posts before this are longer: 17 from 2009 to 2018, and 2026-11-20
  SHORT_DESCRIPTIONS_FROM = Date.new(2026, 11, 24)
  # Posts from this date on have their own share card (bin/share-card)
  CARDS_FROM = Date.new(2027, 1, 5)
  # Jekyll splits a string into one tag per word ("vibe coding" would be two
  # tags), so tags are a list. This post's "agile methodology" predates that.
  STRING_TAGS = %w[2011-12-26-agile-goal-setting.md].freeze
  # As Jekyll reads front matter (Jekyll::Document::YAML_FRONT_MATTER_REGEXP)
  FRONT_MATTER = /\A(---\s*\n.*?\n?)^((---|\.\.\.)\s*$\n?)/m
  POSTS = File.join(ROOT, '_posts')
  POST_NAME = %r{\A\d{4}-\d{2}-\d{2}-[^/]+\.md\z}
  CONFIG = YAML.load_file(File.join(ROOT, '_config.yml'), aliases: true)
  # The build's time zone (timezone: in _config.yml). Jekyll reads post dates
  # and decides which posts are in the future in it, so these checks do too.
  ZONE = CONFIG['timezone']

  Post = Struct.new(:name, :date, :url, :data, :source, :body)

  # Runs the block with the clock in the build's time zone, which Jekyll sets
  # by assigning ENV['TZ'], then puts the test process's zone back
  def self.in_build_zone(zone = ZONE)
    saved = ENV['TZ']
    ENV['TZ'] = zone
    yield
  ensure
    ENV['TZ'] = saved
  end

  # Every post in _posts/, its date and URL worked out as Jekyll does
  # (/blog/:year/:month/:day/:title/, the date from front matter if set, in
  # the build's time zone)
  def self.posts
    @posts ||= Dir.glob('*', base: POSTS).grep(POST_NAME).sort.map do |name|
      source = File.read(File.join(POSTS, name), encoding: 'bom|utf-8')
      match = source.match(FRONT_MATTER)
      data = (YAML.safe_load(match[1], permitted_classes: [Date, Time, Symbol], aliases: true) if match) || {}
      raise "#{name}: front matter should be `key: value` lines" unless data.is_a?(Hash)

      date = data['date'] ? in_build_zone { Time.parse(data['date'].to_s).localtime.to_date } : Date.parse(name[0, 10])
      url = "/blog/#{date.strftime('%Y/%m/%d')}/#{name[11..].delete_suffix('.md')}/"
      Post.new(name, date, url, data, source, match ? match.post_match : source)
    rescue Psych::Exception, ArgumentError => e # Jekyll only logs these and builds on
      raise "#{name}: #{e.message}"
    end
  end

  def posts
    self.class.posts
  end

  # Jekyll publishes other names too (.markdown, .html, subfolders) or drops
  # them silently (no date), and the checks below only read these
  def test_every_file_in_posts_is_named_like_a_post
    odd = Dir.glob('**/*', base: POSTS).reject { |file| File.directory?(File.join(POSTS, file)) }.grep_v(POST_NAME)
    assert_empty odd, 'name posts _posts/YYYY-MM-DD-slug.md'
  end

  def test_posts_carry_the_front_matter_the_layout_and_search_results_need
    refute_empty posts
    problems = posts.filter_map do |post|
      data = post.data
      issues = []
      issues << "set `layout: post`#{", not `layout: #{data['layout']}`" if data['layout']}" unless data['layout'] == 'post'
      issues << 'add a title' if data['title'].to_s.strip.empty?
      issues << "author_id #{data['author_id'].inspect} is not an id in _data/people.yml" unless AUTHOR_IDS.include?(data['author_id'])
      issues << 'add an excerpt (it is the meta description)' if data['excerpt'].to_s.strip.empty?
      tags = data['tags']
      listed = tags.is_a?(Array) && tags.any? && tags.all? { |tag| tag.is_a?(String) && !tag.strip.empty? }
      unless listed || (tags.is_a?(String) && STRING_TAGS.include?(post.name))
        issues << "give tags as a YAML list, one item per tag#{", not `tags: #{tags}`" if tags}"
      end
      "#{post.name}: #{issues.join('; ')}" if issues.any?
    end

    assert_empty problems
  end

  def test_post_descriptions_fit_in_search_results
    checked = posts.select { |post| post.date >= SHORT_DESCRIPTIONS_FROM }
    refute_empty checked
    problems = checked.filter_map do |post|
      field = post.data['description'] ? 'description' : 'excerpt' # seo-tag: description || excerpt
      text = post.data[field].to_s.split.join(' ') # seo-tag collapses whitespace
      if text.empty? && field == 'description'
        "#{post.name}: the description is blank, so the page gets the site's; fill it in or remove it"
      elsif text.length > DESCRIPTION_LIMIT
        "#{post.name}: the #{field} is #{text.length} characters; cut it to #{DESCRIPTION_LIMIT} or fewer"
      end
    end

    assert_empty problems
  end

  # Link previews and feed readers show a post's image:, and a post without
  # one gets the site's default card. From CARDS_FROM on, each post sets its
  # own: a 1200x630 PNG of 300 KB or less, with width, height and alt beside
  # its path. bin/share-card makes one, writing the title into the PNG, so a
  # title edited after the card was made shows up here, as does a card from
  # front matter copied from another post, or the site's default card under
  # any name. A post may set a hand-made image instead, outside
  # images/share/posts/, which has no title to compare.
  def test_new_posts_have_their_own_share_card
    checked = posts.select { |post| post.date >= CARDS_FROM }
    refute_empty checked
    default = CONFIG.dig('company', 'share_image', 'path') or flunk 'no company.share_image.path in _config.yml'
    pixels = ->(path) { ShareCard.png_chunks(File.binread(path)).select { |type, _| type == 'IDAT' } }
    default_pixels = pixels.call(File.join(ROOT, default))
    problems = checked.filter_map do |post|
      make = "run bin/share-card _posts/#{post.name}"
      image = post.data['image']
      unless image.is_a?(Hash) && image['path'].to_s.start_with?('/images/') && image['width'] == ShareCard::WIDTH &&
             image['height'] == ShareCard::HEIGHT && !image['alt'].to_s.strip.empty?
        next "#{post.name}: no share card of its own (image: with a path under /images/, width 1200, height 630 and alt); #{make}"
      end

      file = File.join(ROOT, image['path'])
      next "#{post.name}: #{image['path']} doesn't exist; #{make}" unless File.file?(file)

      card = ShareCard.png_info(file)
      own = ShareCard.card_path(post.name)
      issues = []
      issues << "is #{card[:width]}x#{card[:height]}, not 1200x630" unless [card[:width], card[:height]] == [ShareCard::WIDTH, ShareCard::HEIGHT]
      issues << "is #{File.size(file) / 1024} KB, over #{ShareCard::MAX_BYTES / 1024}" if File.size(file) > ShareCard::MAX_BYTES
      if image['path'] == default || pixels.call(file) == default_pixels # a copy of it, too
        issues << "is the site's default card; #{make}"
      elsif image['path'].start_with?("#{ShareCard::CARDS}/") && image['path'] != own
        issues << "is another post's card; #{make}"
      elsif (image['path'] == own || card[:title]) && card[:title].to_s.split.join(' ') != post.data['title'].to_s.split.join(' ')
        issues << "says #{card[:title].inspect}; #{make} again"
      end
      "#{post.name}: #{image['path']} #{issues.join('; ')}" if issues.any?
    rescue ShareCard::Error => e
      "#{post.name}: #{image['path']} #{e.message}; #{make}"
    end

    assert_empty problems
  end

  # Drafts mark what only the author can fill in as [PLACEHOLDER: ...].
  # Uppercase only, so a CSS or JS [placeholder] selector in a code sample passes.
  def test_no_placeholders_left_in_posts
    refute_empty posts
    problems = posts.flat_map do |post|
      post.source.each_line.with_index(1).filter_map do |line, number|
        placeholder = line[/\[PLACEHOLDER[^\]]*\]?/]
        "#{post.name}:#{number}: fill in or cut #{placeholder[0, 80]}" if placeholder
      end
    end

    assert_empty problems
  end

  # A post's links to other posts, as /blog/YYYY/MM/DD/slug/ URLs or
  # {% post_url %} and {% link _posts/... %} tags, go to posts that exist and
  # are dated on or before the later of the linking post's date and today, so
  # no post links to one that isn't live yet, and a revised older post can
  # link to a newer one that is. Today is the date in the build's time zone,
  # as Jekyll takes it when it leaves out future posts. A /blog/ path on
  # another site (https://about.gitlab.com/blog/2017/...) isn't one of ours.
  def test_posts_link_only_to_posts_published_by_then
    by_url = posts.to_h { |post| [post.url, post] }
    by_name = posts.to_h { |post| [post.name.delete_suffix('.md'), post] }
    today = self.class.in_build_zone { Time.now.to_date }
    found = 0
    problems = posts.flat_map do |post|
      linked = post.body.scan(%r{(?:(?:https?:)?//(?i:(?:www\.)?velocitylabs\.io)|(?<![\w./-]))(/blog/\d{4}/\d{2}/\d{2}/[\w-]+)})
                   .flatten.map { |path| [path, by_url["#{path}/"]] }
      linked += post.body.scan(/\{%-?\s*post_url\s+(\S+?)\s*-?%\}/).flatten.map { |name| [name, by_name[name]] }
      linked += post.body.scan(%r{\{%-?\s*link\s+_posts/(\S+?)\.\w+\s*-?%\}}).flatten.map { |name| [name, by_name[name]] }
      found += linked.size
      linked.uniq.filter_map do |link, target|
        if target.nil?
          "#{post.name}: #{link} is not a post in _posts/"
        elsif target.date > [post.date, today].max
          "#{post.name} (#{post.date}): #{link} isn't live until #{target.date}, after this post's date and today (#{today}); " \
            'link only to posts that are live by then'
        end
      end
    end

    assert found.positive?, 'found no links between posts: has the link pattern stopped matching?'
    assert_empty problems
  end

  # A post goes live at midnight Arizona time on its date, the day
  # publish-scheduled-posts.yml works out in Arizona time too. Heroku and CI
  # run in UTC, so before _config.yml set timezone, a deploy after 5pm Arizona
  # time built the next day's post: the merge deployed at 2026-12-29 00:16 UTC
  # (5:16pm on Dec 28 in Arizona) published the Dec 29 post. This reads a
  # two-post site through Jekyll, with the build's time zone, future: setting
  # and permalink from _config.yml, a UTC machine clock, and the build's time
  # fixed to that evening, then to one second past midnight in Arizona, then
  # to either side of midnight on July 1. The July post holds the zone to
  # Arizona's: a zone that keeps daylight saving time, like Denver's, would
  # publish it at 11pm Arizona time the night before.
  def test_a_post_goes_live_at_midnight_in_arizona_not_the_evening_before
    Dir.mktmpdir do |source|
      FileUtils.mkdir_p(File.join(source, '_posts'))
      File.write(File.join(source, '_posts', '2026-12-29-due.md'), "---\ntitle: Due\n---\nBody\n")
      File.write(File.join(source, '_posts', '2027-07-01-summer.md'), "---\ntitle: Summer\n---\nBody\n")
      built_at = lambda do |time|
        self.class.in_build_zone('UTC') do # the machine clock on Heroku and CI; Jekyll changes it to timezone:
          # Jekyll caches each post date it parses, in the zone of the first
          # parse, for the whole process, and site_test.rb reads the real
          # 2026-12-29 post. Without a fresh cache that earlier read, not this
          # build's zone, would decide when this post goes live.
          Jekyll::Utils.instance_variable_set(:@parse_date_cache, nil)
          site = Jekyll::Site.new(Jekyll.configuration(
            'skip_config_files' => true, 'source' => source, 'destination' => File.join(source, '_site'),
            'plugins' => [], 'timezone' => ZONE, 'future' => CONFIG['future'], 'permalink' => CONFIG['permalink'],
            'time' => time
          ))
          site.read
          site.posts.docs.map(&:url)
        end
      end
      level = Jekyll.logger.level
      Jekyll.logger.log_level = :error # Jekyll warns about each future post it skips

      assert_empty built_at.call('2026-12-29 00:16:09 +0000'),
                   'a deploy at 5:16pm Arizona time on Dec 28 built the Dec 29 post: set timezone: America/Phoenix in _config.yml'
      assert_equal ['/blog/2026/12/29/due/'], built_at.call('2026-12-29 07:00:01 +0000'),
                   'a build one second past midnight Arizona time on Dec 29 left out the Dec 29 post'
      assert_equal ['/blog/2026/12/29/due/'], built_at.call('2027-07-01 06:59:59 +0000'),
                   'a build at 11:59pm Arizona time on June 30 built the July 1 post: set timezone: America/Phoenix in _config.yml'
      assert_equal ['/blog/2026/12/29/due/', '/blog/2027/07/01/summer/'], built_at.call('2027-07-01 07:00:01 +0000'),
                   'a build one second past midnight Arizona time on July 1 left out the July 1 post'
    ensure
      Jekyll::Utils.instance_variable_set(:@parse_date_cache, nil) # this test's parses stay out of later tests
      Jekyll.logger.log_level = level if level
    end
  end
end
