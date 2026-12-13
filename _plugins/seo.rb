require 'jekyll-seo-tag'

# Bridges our front matter to jekyll-seo-tag and jekyll-feed.
#
# - Posts reference authors by author_id (see _data/people.yml), but both
#   plugins expect an `author`, so resolve it here, with what the JSON-LD
#   needs to tell the author apart from anyone else of that name: their own
#   site, their other profiles and, unless they're marked former in
#   people.yml, the company they work for.
# - Every page shares the share card (company.share_image) as its social
#   image unless it sets its own image path. Older posts have image hashes
#   without a path, which seo-tag would otherwise treat as "no image".
# - Paginated blog pages (/blog/2/ and up) stay out of the sitemap; they
#   only list posts that are already in it.
# - Pages marked noindex stay out of the sitemap too, so Google never sees
#   a submitted URL that asks not to be indexed.
# - Posts and service pages get breadcrumbs for search results
#   (_includes/site/breadcrumbs.html).
#
# A revised post's dateModified needs nothing here: seo-tag reads
# last_modified_at from front matter, as jekyll-sitemap (lastmod) and
# jekyll-feed (updated) do.
#
# Runs as a pre_render hook (after all generators) so pages added by
# generators like jekyll-paginate are covered too.
module VelocityLabs
  module SeoData
    def self.apply(site)
      people = site.data['people'].to_h { |person| [person['id'], person] }
      services = site.data['services'].to_h { |service| [service['id'], service] }
      pages_by_url = site.pages.to_h { |page| [page.url, page] }
      share_image = site.config['company']['share_image']
      company = {
        '@type' => 'Organization',
        '@id'   => "#{site.config['url']}/#organization", # as _includes/site/jsonld.html names it
        'name'  => site.config['company']['name'],
        'url'   => "#{site.config['url']}/"
      }

      (site.pages + site.posts.docs).each do |page|
        if (person = people[page.data['author_id']])
          page.data['author'] ||= author(person, company)
        end
        page.data['breadcrumbs'] ||= breadcrumbs(page, pages_by_url, services)

        image = page.data['image']
        unless image.is_a?(String) || (image.is_a?(Hash) && image['path'])
          page.data['image'] = share_image.dup
        end

        page.data['sitemap'] = false if page.respond_to?(:pager) && page.pager && page.pager.page > 1
        page.data['sitemap'] = false if page.data['noindex']
      end
    end

    # The author's url is the byline's link: their own site, or GitHub for
    # those without one. Their other links are the same person elsewhere.
    # Someone who has left (former: true) no longer works for the company.
    def self.author(person, company)
      links = person['links'].to_h.reject { |_, link| link.to_s.strip.empty? }
      url = links['rss'] || links['github']
      {
        'name'      => person['name'],
        'twitter'   => links['twitter'].to_s.split('/').last,
        'url'       => url,
        'same_as'   => links.values - [url],
        'works_for' => (company unless person['former'])
      }.compact
    end

    # Posts: Home, Blog, the post. Service pages: Home, the service page above
    # this one if there is one (/code-audit/ above /code-audit/python/), then
    # this one. A service's own page takes the service's name; its other pages
    # are named by the eyebrow over their heading, not their long titles.
    def self.breadcrumbs(page, pages_by_url, services)
      home = { 'name' => 'Home', 'url' => '/' }
      if page.is_a?(Jekyll::Document)
        return [home, { 'name' => 'Blog', 'url' => '/blog/' }, { 'name' => page.data['title'], 'url' => page.url }]
      end
      return unless page.data['layout'] == 'service'

      parent = pages_by_url[page.url.sub(%r{[^/]+/\z}, '')]
      trail = [parent, page].compact.select { |p| p.data['layout'] == 'service' }
      crumbs = trail.map do |p|
        service = services[p.data['service']]
        name = service && service['url'] == p.url ? service['name'] : p.data['eyebrow'] || p.data['title']
        { 'name' => name, 'url' => p.url }
      end
      [home, *crumbs]
    end
  end

  # Changes to seo-tag's JSON-LD. Its public methods are the JSON-LD's keys.
  module SeoJsonLd
    # seo-tag names the publisher after the page author, so every post would
    # claim its author as the publishing organization. Use the site title.
    def publisher
      output = super
      output['name'] = page_drop.site_title if output && page_drop.site_title
      output
    end

    # seo-tag gives the author a name and url; add the rest SeoData resolved
    def author
      output = super
      return output unless output

      same_as = page_drop.author['same_as']
      output['sameAs'] = same_as if same_as.is_a?(Array) && same_as.any?
      output['worksFor'] = page_drop.author['works_for'] if page_drop.author['works_for']
      output
    end
  end
end

Jekyll::Hooks.register(:site, :pre_render) { |site| VelocityLabs::SeoData.apply(site) }
Jekyll::SeoTag::JSONLDDrop.prepend(VelocityLabs::SeoJsonLd)
