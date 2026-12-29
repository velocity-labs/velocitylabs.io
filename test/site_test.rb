require_relative 'test_helper'
require 'nokogiri'
require 'yaml'

# Checks across the built pages in _site/: what every listed page needs, the
# lists that come from one data file, and links that have to resolve
class SiteTest < AppTest
  ROOT = File.expand_path('..', __dir__)
  SITE = File.join(ROOT, '_site')
  LIVE = %r{\Ahttps?://(www\.)?velocitylabs\.io}
  # What the author card under a post (_layouts/post.html) says after the
  # author's name for each kind of link in people.yml. Only rss is their own
  # site; every other link names where it goes.
  AUTHOR_LINK_LABELS = {
    'rss'      => "'s website",
    'github'   => ' on GitHub',
    'twitter'  => ' on Twitter',
    'linkedin' => ' on LinkedIn'
  }.freeze

  # jekyll_site's Jekyll.configuration sets ENV['TZ'] to _config.yml's
  # timezone, and its templates render in that zone until the test ends, so
  # the zone goes back afterwards instead of leaking into later tests
  def setup
    super
    @tz = ENV['TZ']
  end

  def teardown
    ENV['TZ'] = @tz
    super
  end

  def built(path)
    Nokogiri::HTML(File.read(File.join(SITE, path, 'index.html')))
  end

  def listed_paths
    File.read(File.join(SITE, 'sitemap.xml')).scan(%r{<loc>([^<]+)</loc>}).flatten
        .map { |url| url.sub(LIVE, '') }.reject { |path| path.end_with?('.pdf') }
  end

  def test_every_listed_page_has_one_h1_a_title_a_description_and_a_share_image
    titles = {}
    problems = listed_paths.filter_map do |path|
      doc = built(path)
      titles[path] = doc.at_css('title')&.text.to_s.strip
      issues = []
      issues << "#{doc.css('h1').size} h1s" unless doc.css('h1').size == 1
      issues << 'no title' if titles[path].empty?
      issues << 'no description' if doc.at_css('meta[name="description"]')&.[]('content').to_s.strip.empty?
      issues << 'noindex' if doc.at_css('meta[name="robots"][content*="noindex"]')
      image = doc.at_css('meta[property="og:image"]')&.[]('content').to_s.sub(LIVE, '')
      issues << "share image #{image.inspect} not found" unless image.start_with?('/') && File.file?(File.join(SITE, image))
      "#{path}: #{issues.join(', ')}" if issues.any?
    end

    assert_empty problems
    assert_empty titles.group_by { |_, title| title }.select { |_, pages| pages.size > 1 }.keys, 'titles used twice'
  end

  # A broken Liquid tag or filter leaves its source on the page, like a stray
  # "| slugify }}" after the technology pills. Code samples in posts may show
  # Liquid on purpose, so pre, code, script and style are skipped.
  def test_no_unrendered_liquid
    liquid = /\{\{|\}\}|\{%|%\}/
    # every built page, including drafts and others left out of the sitemap
    built_paths = Dir.glob('**/index.html', base: SITE).reject { |file| file.start_with?('vite/') }
                     .map { |file| "/#{File.dirname(file)}/".sub(%r{\A/\./\z}, '/') }
    problems = built_paths.flat_map do |path|
      doc = built(path)
      doc.css('pre, code, script, style').each(&:remove)
      text = doc.xpath('//text()').map(&:text).grep(liquid).map { |t| "#{path}: #{t.strip[0, 80]}" }
      attrs = doc.xpath('//@*').map(&:value).grep(liquid).map { |v| "#{path}: attribute #{v[0, 80]}" }
      (text + attrs).uniq
    end

    assert_empty problems
  end

  # Other sites link to these sections of the home page
  def test_home_page_keeps_its_linked_sections
    home = built('/')
    %w[about projects team contact].each { |id| assert home.at_css("##{id}"), "the home page lost ##{id}" }
  end

  # _data/services.yml drives the home page's list, the footer and the
  # contact form's options
  def test_service_lists_follow_services_yml
    services = YAML.load_file(File.join(ROOT, '_data/services.yml'))
    home = built('/')

    assert_equal services.select { |s| s['home'] }.map { |s| s['url'] }, home.css('.svc-list > li > a').map { |a| a['href'] }
    assert_equal services.select { |s| s['footer'] }.map { |s| [s['footer'], s['url']] },
                 home.xpath('//footer//h2[.="Services"]/following-sibling::ul[1]//a').map { |a| [a.text, a['href']] }
    assert_equal services.select { |s| s['need'] && !s['own_page'] }.map { |s| s['id'] },
                 home.css('input[name="need"][type="radio"]').map { |input| input['value'] }

    # a service page's form sends its service instead of asking
    services.select { |s| s['need'] }.each do |service|
      sent = built(service['url']).css('input[name="need"]').map { |input| [input['type'], input['value']] }
      assert_equal [['hidden', service['id']]], sent, "#{service['url']} should send #{service['id']} without asking"
    end
  end

  # The home page's structured data comes from the same settings as the footer
  # _data/extensions.yml drives the cards on /extensions/ and a page for each,
  # whose support form sends that extension
  def test_extension_pages_follow_extensions_yml
    extensions = YAML.load_file(File.join(ROOT, '_data/extensions.yml'))
    overview = built('/extensions/')
    assert_equal extensions.map { |e| "/extensions/#{e['id']}/" }, overview.css('.ext-card-link').map { |a| a['href'] }
    extensions.each do |extension|
      page = built("/extensions/#{extension['id']}/")
      assert_equal extension['name'], page.at_css('h1').text.strip
      assert page.at_css('#privacy'), "#{extension['id']} has no privacy section"
      assert_equal extension['id'], page.at_css('#contact input[name="extension"]')&.[]('value')
      assert_equal extension['screenshots'].size, page.css('.shots img').size
      (extension['stores'] || {}).each_key do |store|
        assert File.file?(File.join(ROOT, "images/extensions/badges/#{store}.svg")), "no #{store} badge in images/extensions/badges/"
      end
      others = extensions.reject { |e| e == extension }.map { |e| "/extensions/#{e['id']}/" }
      assert_equal others, page.css('.ext-more .ext-card-link').map { |a| a['href'] }
      refute page.at_css('#contact a[href*="calendly"], #contact .direct'), "#{extension['id']}'s support form offers a call"
    end
  end

  # _data/apps.yml drives the cards on /apps/ and a page for each, whose
  # privacy and support anchors the apps' About windows link to
  def test_app_pages_follow_apps_yml
    apps = YAML.load_file(File.join(ROOT, '_data/apps.yml'))
    overview = built('/apps/')
    assert_equal apps.map { |a| "/apps/#{a['id']}/" }, overview.css('.ext-card-link').map { |a| a['href'] }
    apps.each do |app|
      page = built("/apps/#{app['id']}/")
      assert_equal app['name'], page.at_css('h1').text.strip
      assert page.at_css('#privacy'), "#{app['id']} has no privacy section"
      assert_equal app['id'], page.at_css('#contact input[name="app"]')&.[]('value')
      assert_equal (app['screenshots'] || []).size, page.css('.shots img').size
      assert File.file?(File.join(ROOT, 'images/apps/badges/mac-app-store.svg')), 'no Mac App Store badge' if app['store']
      refute page.at_css('#contact a[href*="calendly"], #contact .direct'), "#{app['id']}'s support form offers a call"
    end
  end

  def test_business_details_match_the_config
    config = YAML.load_file(File.join(ROOT, '_config.yml'), aliases: true)
    company = config['company']
    business = structured_data('/').find { |data| data['@type'] == 'Organization' }

    assert_equal config['social']['links'], business['sameAs']
    business['sameAs'].each { |link| assert_match %r{\Ahttps://\S+\z}, link, "the company's profiles" }
    assert business['sameAs'].any? { |link| link.start_with?('https://www.linkedin.com/company/') },
           "the company's profiles leave out its LinkedIn page: #{business['sameAs']}"
    assert_equal company['name'], business['name']
    assert_equal "1#{company['phone'].delete('^0-9')}", business['telephone'].delete('^0-9')
    assert_equal company['email'], business['email']
    assert_equal company['founded'].to_s, business['foundingDate']
    assert_equal [company['address']['street'], company['address']['city'], company['address']['state'], company['address']['zip'].to_s],
                 business['address'].values_at('streetAddress', 'addressLocality', 'addressRegion', 'postalCode')
  end

  # Technology pills link to /portfolio/?tech=<slug>, which should open with a
  # filter for that technology
  def test_every_technology_link_has_a_portfolio_filter
    filters = File.read(File.join(SITE, 'portfolio/index.html')).scan(/data-tech="([^"]+)"/).flatten
    linked = Dir[File.join(SITE, '**/*.html')].flat_map do |path|
      File.read(path).scan(%r{/portfolio/\?tech=([^"&#]+)}).flatten
    end.uniq

    refute_empty linked
    assert_empty linked - filters, 'technologies linked with no portfolio filter'
  end

  # Every link and image on every built page (posts left out of the sitemap
  # included) reaches a page that loads, after at most one redirect, and every
  # #anchor exists there. Links to other sites are bin/check-links' job.
  def test_internal_links_and_anchors_resolve
    broken = []
    absolute = []

    Dir[File.join(SITE, '**/*.html')].each do |file|
      from = file.delete_prefix(SITE).delete_suffix('index.html')
      doc = Nokogiri::HTML(File.read(file))
      doc.css('body a[href], body img[src]').each do |node|
        link = node['href'] || node['src']
        next if link.match?(/\A(mailto|tel|javascript):/)
        next absolute << "#{from}: #{link}" if link.match?(LIVE)
        next if link.match?(%r{\A(https?:)?//})

        target = URI.join("http://example.org#{from}", link)
        status, body = resolve([target.path, target.query].compact.join('?'))
        next broken << "#{from}: #{link} (#{status})" unless status == 200
        next if target.fragment.to_s.empty?

        page = target.path == URI.join("http://example.org#{from}", '').path ? doc : Nokogiri::HTML(body)
        broken << "#{from}: #{link} (no ##{target.fragment} there)" unless page.at_css("[id='#{target.fragment}']")
      end
    end

    assert_empty broken.uniq, 'internal links that go nowhere'
    assert_empty absolute.uniq, 'links to this site should be relative, so they work on any host'
  end

  # Markdown copies for AI tools (_plugins/markdown_export.rb), and llms.txt
  def test_markdown_copies_and_llms_txt
    copies = Dir[File.join(SITE, '**/*.md')]
    refute_empty copies
    copies.each do |file|
      text = File.read(file)
      assert_match(/\A# \S/, text, "#{file} starts without its heading")
      assert_includes text, '- URL: https://velocitylabs.io/', "#{file} doesn't say where it came from"
    end

    llms = File.read(File.join(SITE, 'llms.txt'))
    YAML.load_file(File.join(ROOT, '_data/services.yml')).each do |service|
      assert_includes llms, "https://velocitylabs.io#{service['url'].chomp('/')}.md", "llms.txt leaves out #{service['name']}"
    end
    refute_match %r{/ruby-on-rails/(code-audits|maintenance)}, llms
  end

  # Each post's author in its structured data is someone search engines can
  # tell apart from anyone else of that name: their own site (the byline's
  # link), their other profiles, and the company, by the home page's @id,
  # unless people.yml marks them former. Posts also get breadcrumbs. All from
  # _plugins/seo.rb. The author card under the post links to the same places
  # and shows their title from people.yml.
  def test_posts_name_their_author_and_place_in_the_site
    people = YAML.load_file(File.join(ROOT, '_data/people.yml')).to_h { |person| [person['name'], person] }
    company = structured_data('/').find { |data| data['@type'] == 'Organization' }
    posts = listed_paths.grep(%r{\A/blog/\d{4}/})
    refute_empty posts
    checked = { current: 0, former: 0 }
    on_linkedin = 0

    posts.each do |path|
      data = structured_data(path)
      post = data.find { |item| item['@type'] == 'BlogPosting' }
      author = post['author']
      person = people.fetch(author['name'])
      links = person['links'].to_h
      assert_match %r{\Ahttps://\S+\z}, author['url'].to_s, "#{path}: #{author['name']} needs an rss or github link"
      assert_equal links['rss'] || links['github'], author['url'], path
      (author['sameAs'] || []).each { |link| assert_match %r{\Ahttps://\S+\z}, link, "#{path}: #{author['name']}'s links" }
      assert_equal links.values - [author['url']], author['sameAs'] || [], path

      card = built(path).css('.author-card .author-links a').to_h { |link| [link['href'], link['aria-label']] }
      assert_equal links.values.sort, card.keys.sort, "#{path}: the author card's links"
      links.each do |key, link|
        where = AUTHOR_LINK_LABELS.fetch(key) { flunk "no label for #{key} links: add one to _layouts/post.html and AUTHOR_LINK_LABELS" }
        assert_equal "#{author['name']}#{where}", card[link], "#{path}: #{key} link's label"
      end
      assert_equal person['title'], built(path).at_css('.author-card .role')&.text, "#{path}: the author card's title"
      on_linkedin += 1 if links.key?('linkedin')

      assert_includes [nil, true, false], person['former'], "#{author['name']}'s former flag in people.yml should be true or false, unquoted"
      if person['former']
        refute author.key?('worksFor'), "#{path}: #{author['name']} no longer works for #{company['name']}"
        checked[:former] += 1
      else
        assert_equal company['@id'], author.dig('worksFor', '@id'), path
        checked[:current] += 1
      end

      crumbs = data.find { |item| item['@type'] == 'BreadcrumbList' }['itemListElement']
      assert_equal %w[Home Blog], crumbs.first(2).map { |crumb| crumb['name'] }, path
      assert_equal [1, 2, 3], crumbs.map { |crumb| crumb['position'] }, path
      assert_equal post['url'], crumbs.last['item'], path
    end

    # Both kinds of author have listed posts, so both branches above ran
    assert checked.values.all?(&:positive?), "posts checked by kind of author: #{checked}"
    assert on_linkedin.positive?, 'no listed post has an author with a LinkedIn profile'
  end

  # Service pages' breadcrumbs: Home, the service page above this one if
  # there is one, then this page, named as _data/services.yml names it
  def test_service_pages_have_breadcrumbs
    services = YAML.load_file(File.join(ROOT, '_data/services.yml'))
    services.each do |service|
      crumbs = structured_data(service['url']).find { |item| item['@type'] == 'BreadcrumbList' }['itemListElement']
      assert_equal [['Home', 'https://velocitylabs.io/'], [service['name'], "https://velocitylabs.io#{service['url']}"]],
                   crumbs.map { |crumb| crumb.values_at('name', 'item') }
    end

    crumbs = structured_data('/code-audit/python/').find { |item| item['@type'] == 'BreadcrumbList' }['itemListElement']
    assert_equal ['Home', 'Code audit', 'Python code audit'], crumbs.map { |crumb| crumb['name'] }
  end

  # A revised post can set last_modified_at in its front matter, which
  # seo-tag reports as the post's dateModified (and article:modified_time).
  # No post sets it yet, so this renders the head of one that does.
  def test_last_modified_at_becomes_date_modified
    site = jekyll_site
    post = site.posts.docs.first # the oldest, published long before
    post.data['last_modified_at'] = Date.new(2026, 12, 1) # as YAML reads `last_modified_at: 2026-12-01`
    VelocityLabs::SeoData.apply(site)

    head = Nokogiri::HTML(Liquid::Template.parse('{% seo %}').render!({}, registers: { site: site, page: post.to_liquid }))
    data = JSON.parse(head.at_css('script[type="application/ld+json"]').text)
    assert_match(/\A2026-12-01T/, data['dateModified'])
    refute_match(/\A2026-12-01T/, data['datePublished'])
    assert_match(/\A2026-12-01T/, head.at_css('meta[property="article:modified_time"]')['content'])
  end

  # Readers see the day each post went out, in its header and on every page
  # of the blog index, as text on the page and not only for screen readers
  # (class sr).
  def test_post_pages_and_the_blog_index_show_each_posts_date
    posts = Dir.glob(File.join(SITE, 'blog/[0-9][0-9][0-9][0-9]/*/*/*/index.html'))
               .map { |file| file.delete_prefix(SITE).delete_suffix('index.html') }
    refute_empty posts
    posts.each do |path|
      time = built(path).at_css('.post-head .post-meta time[itemprop="datePublished"]')
      refute_nil time, "#{path}: no date in the post's header"
      assert_equal posted_on(path), time.text, path
      assert visible?(time), "#{path}: the date in the post's header is only for screen readers"
    end

    listed = (1..).lazy.map { |n| File.join(SITE, n == 1 ? 'blog' : "blog/#{n}", 'index.html') }
                  .take_while { |file| File.exist?(file) }
                  .flat_map { |file| Nokogiri::HTML(File.read(file)).css('.posts li').to_a }.to_a
    assert_equal posts.sort, listed.map { |item| item.at_css('h2 a')['href'] }.sort, 'every built post in the blog index, once'
    listed.each do |item|
      link = item.at_css('h2 a')['href']
      time = item.at_css('.post-meta time')
      refute_nil time, "#{link}: no date in the blog index"
      assert_equal posted_on(link), time.text, link
      assert visible?(time), "#{link}: the date in the blog index is only for screen readers"
    end
  end

  # A post revised on a later day says so in its header, from
  # last_modified_at: "Updated" and the day. No post sets it yet, so this
  # renders the post layout for one that does, one revised the day it went
  # out, and one that isn't revised.
  def test_a_revised_post_shows_when_it_was_updated
    site = jekyll_site
    post = site.posts.docs.first
    post.data['last_modified_at'] = Date.new(2026, 12, 1) # as YAML reads `last_modified_at: 2026-12-01`
    meta = post_meta(site, post)
    updated = meta.at_css('time[itemprop="dateModified"]')
    refute_nil updated, 'a post revised on a later day shows when'
    assert_equal ['2026-12-01', 'December 1, 2026'], [updated['datetime'], updated.text]
    assert_includes meta.text.gsub(/[[:space:]]+/, ' '), 'Updated December 1, 2026'
    assert visible?(updated)

    post.data['last_modified_at'] = post.date.to_date
    assert_nil post_meta(site, post).at_css('time[itemprop="dateModified"]'), 'revised the day it went out'
    post.data['last_modified_at'] = post.date + (15 * 3600)
    assert_nil post_meta(site, post).at_css('time[itemprop="dateModified"]'), 'revised later the day it went out'

    post.data.delete('last_modified_at')
    meta = post_meta(site, post)
    assert_nil meta.at_css('time[itemprop="dateModified"]'), 'not revised'
    refute_includes meta.text, 'Updated'
  end

  private

  # The site read from source, for rendering a template outside the build.
  # _config.yml's plugins_dir is relative to where Jekyll runs, and a disk
  # cache would clear the real build's (its config differs from this one).
  def jekyll_site
    require 'jekyll'
    site = Jekyll::Site.new(Jekyll.configuration('source' => ROOT, 'plugins_dir' => File.join(ROOT, '_plugins'),
                                                 'disable_disk_cache' => true, 'quiet' => true))
    site.read
    site
  end

  # The meta line in a post's header, rendered with the post layout alone
  def post_meta(site, post)
    payload = site.site_payload
    payload['page'] = post.to_liquid
    html = Liquid::Template.parse(site.layouts.fetch('post').content).render!(payload, registers: { site: site, page: payload['page'] })
    Nokogiri::HTML(html).at_css('.post-head .post-meta')
  end

  # A post's date, as readers see it, from its /blog/YYYY/MM/DD/ path
  def posted_on(path)
    year, month, day = path.match(%r{/blog/(\d{4})/(\d{2})/(\d{2})/}).captures.map(&:to_i)
    Date.new(year, month, day).strftime('%B %-d, %Y')
  end

  # Not inside an element that only screen readers get
  def visible?(node)
    node.xpath('ancestor-or-self::*[contains(concat(" ", normalize-space(@class), " "), " sr ")]').empty?
  end

  # The JSON-LD blocks on a built page, parsed
  def structured_data(path)
    built(path).css('script[type="application/ld+json"]').map { |script| JSON.parse(script.text) }
  end

  # => [status, body] for a path on this site, following one same-site redirect
  def resolve(target)
    @resolved ||= {}
    @resolved[target] ||= begin
      get target
      if last_response.redirect?
        location = URI(last_response.location)
        get [location.path, location.query].compact.join('?') if [nil, 'example.org'].include?(location.host)
      end
      [last_response.status, last_response.body]
    end
  end

  # analytics.js sends book_call for links to these hosts, and GA only loads
  # on the live host with the IDs from _config.yml
  def test_analytics_loads_on_the_live_site_and_sees_every_booking_link
    config = YAML.load_file(File.join(ROOT, '_config.yml'), aliases: true)
    booking = URI(config['booking_url']).host
    assert_includes %w[calendar.app.google calendar.google.com], booking

    script = built('/').css('head script').map(&:text).join
    assert_includes script, "location.hostname === 'velocitylabs.io'"
    assert_includes script, "gtag('config', '#{config['google']['analytics_id']}')"
    assert_includes script, "gtag/js?id=#{config['google']['analytics_id']}"
    assert_includes script, "gtag('config', '#{config['google']['ads_id']}')"
  end
end
