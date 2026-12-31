require 'minitest/autorun'
require 'tmpdir'
require 'yaml'
load File.expand_path('../bin/share-card', __dir__) unless defined?(ShareCard)

# bin/share-card's parts that need no Chrome (CI has none): the card's path,
# the image: block it writes into a post, the title it keeps in the PNG, and
# the template's escaping. Rendering a card is checked by hand (CLAUDE.md).
class ShareCardTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)
  NAME = '2027-01-05-rescue-or-rewrite-ai-built-apps.md'
  TITLE = 'Rescue or rewrite? A decision test for AI-built apps'
  POST = <<~MARKDOWN
    ---
    layout: post
    title: "#{TITLE}"
    author_id: 1
    excerpt: >-
      Most AI-built apps are worth rescuing.
    tags:
    - vibe coding
    ---

    Body text, with a --- rule below it.

    ---
  MARKDOWN
  BLOCK = <<~YAML
    image:
      path: /images/share/posts/2027-01-05-rescue-or-rewrite-ai-built-apps.png
      width: 1200
      height: 630
      alt: "Rescue or rewrite? A decision test for AI-built apps"
  YAML
  # A hand-made image set before the tags
  HAND_MADE = POST.sub("tags:\n", "image:\n  path: /images/apps/nocturnal/share.png\n  width: 1200\n  height: 630\n  alt: Nocturnal's icon\ntags:\n")

  def image(title = TITLE)
    ShareCard.card_image("_posts/#{NAME}", title)
  end

  def data(source)
    ShareCard.front_matter(source).first
  end

  def test_the_card_is_named_after_the_post_file
    assert_equal '/images/share/posts/2027-01-05-rescue-or-rewrite-ai-built-apps.png', ShareCard.card_path("_posts/#{NAME}")
    assert_equal({ 'path' => ShareCard.card_path(NAME), 'width' => 1200, 'height' => 630, 'alt' => TITLE }, image)
    assert_raises(ShareCard::Error) { ShareCard.card_path('_posts/rescue-or-rewrite.md') }
  end

  def test_a_post_without_an_image_gets_the_block_before_its_closing_dashes_and_nothing_else_changes
    updated, status = ShareCard.with_image(POST, image)

    assert_equal :added, status
    assert_equal POST.sub("- vibe coding\n---\n", "- vibe coding\n#{BLOCK}---\n"), updated
    assert_equal image, data(updated)['image']
  end

  def test_a_post_whose_block_matches_is_left_alone
    post = ShareCard.with_image(POST, image).first

    assert_equal [post, :unchanged], ShareCard.with_image(post, image)
  end

  def test_a_new_title_updates_the_cards_own_block_in_place
    carded = ShareCard.with_image(POST.sub(TITLE, 'Rescue or rewrite?'), image('Rescue or rewrite?')).first
    retitled = carded.sub('title: "Rescue or rewrite?"', "title: \"#{TITLE}\"")
    updated, status = ShareCard.with_image(retitled, image)

    assert_equal :updated, status
    assert_equal ShareCard.with_image(POST, image).first, updated
  end

  def test_a_post_with_another_image_stops_unless_told_to_replace_it
    error = assert_raises(ShareCard::Error) { ShareCard.with_image(HAND_MADE, image) }
    assert_match '--replace', error.message

    updated, status = ShareCard.with_image(HAND_MADE, image, replace: true)
    assert_equal :replaced, status
    assert_equal POST.sub("tags:\n", "#{BLOCK}tags:\n"), updated
  end

  def test_a_one_line_image_is_replaced_too
    post = POST.sub("tags:\n", "image: /images/share.png\ntags:\n")
    updated, status = ShareCard.with_image(post, image, replace: true)

    assert_equal :replaced, status
    assert_equal POST.sub("tags:\n", "#{BLOCK}tags:\n"), updated
  end

  def test_quotes_and_backslashes_in_the_title_survive_as_alt_text
    title = 'Say "rewrite" \ don’t, café'
    updated, = ShareCard.with_image(POST, image(title))

    assert_equal title, data(updated)['image']['alt']
  end

  def test_the_title_written_into_a_png_reads_back
    original = File.binread(File.join(ROOT, 'images/share.png'))
    title = '“Rescue” or rewrite? A café’s test'
    png = ShareCard.with_title(ShareCard.with_title(original, 'An older title'), title)

    Dir.mktmpdir do |dir|
      path = File.join(dir, 'card.png')
      File.binwrite(path, png)
      assert_equal({ width: 1200, height: 630, title: title }, ShareCard.png_info(path))
    end
    assert_equal ShareCard.png_chunks(original), ShareCard.png_chunks(png).reject { |type, _| type == 'iTXt' },
                 'adding the title changed the image'
  end

  def test_png_info_reads_a_png_without_a_title
    assert_equal({ width: 1200, height: 630, title: nil }, ShareCard.png_info(File.join(ROOT, 'images/share.png')))
  end

  def test_png_info_stops_at_a_file_that_isnt_a_whole_png
    Dir.mktmpdir do |dir|
      text = File.join(dir, 'card.png')
      File.write(text, 'not a picture')
      assert_raises(ShareCard::Error) { ShareCard.png_info(text) }

      cut = File.join(dir, 'cut.png')
      File.binwrite(cut, File.binread(File.join(ROOT, 'images/share.png'), 4096))
      assert_raises(ShareCard::Error) { ShareCard.png_info(cut) }

      damaged = File.join(dir, 'damaged.png')
      bytes = File.binread(File.join(ROOT, 'images/share.png'))
      bytes.setbyte(1000, bytes.getbyte(1000) ^ 0xFF) # inside the first IDAT chunk
      File.binwrite(damaged, bytes)
      assert_match 'checksum', assert_raises(ShareCard::Error) { ShareCard.png_info(damaged) }.message
    end
  end

  def test_the_template_escapes_the_title_author_and_eyebrow
    page = ShareCard::Card.new(title: 'Tags like <b> & "quotes"', eyebrow: 'Notes & <i>', author: 'O\'Brien <x>',
                               logo: '<svg></svg>', fonts: { 'montserrat' => 'file:///m.woff2', 'atkinson' => 'file:///a.woff2' },
                               sizes: ShareCard::SIZES).page

    assert_includes page, '<h1 id="title">Tags like &lt;b&gt; &amp; &quot;quotes&quot;</h1>'
    assert_includes page, 'Notes &amp; &lt;i&gt;'
    assert_includes page, 'By O&#39;Brien &lt;x&gt;'
    refute_includes page, '<b>'
  end

  # What the template's script writes on <body>, as Chrome serializes it
  def rendered(changes = {})
    found = { 'font' => 'true', 'missing' => '', 'size' => '64', 'lines' => "Is A &gt; B\nor &quot;C&quot;?",
              'room' => 'true', 'done' => 'true' }.merge(changes).compact
    "<html><head></head><body #{found.map { |key, value| %(data-#{key}="#{value}") }.join(' ')}>\n<main></main></body></html>"
  end

  def fit_error(changes)
    assert_raises(ShareCard::Error) { ShareCard.fit(rendered(changes)) }.message
  end

  def test_the_rendered_page_gives_the_title_size_and_lines
    assert_equal({ size: 64, lines: ['Is A > B', 'or "C"?'] }, ShareCard.fit(rendered))
  end

  def test_each_problem_the_page_reports_stops_the_card_with_its_own_message
    assert_match 'script failed in Chrome: TypeError: x is null', fit_error('error' => 'TypeError: x is null', 'done' => nil)
    assert_match "didn't finish", fit_error('done' => nil)
    assert_match "fonts didn't load", fit_error('font' => 'false')
    assert_match 'have no Ł →', fit_error('missing' => 'Ł →')
    assert_match 'more than 4 lines', fit_error('size' => 'none', 'room' => 'false')
    assert_match 'runs into the logo', fit_error('room' => 'false')
    assert_match 'no title size', fit_error('size' => '')
  end

  # The page can't see a character that its fallback fonts lack as well
  def test_emoji_and_other_scripts_are_caught_before_rendering
    assert_equal ['🚀 (U+1F680)', '不 (U+4E0D)', "\u{FE0F} (U+FE0F)", 'Ж (U+0416)'],
                 ShareCard.foreign("Shipping 🚀 faster, 不 ❤️ Ж 🚀")
    assert_empty ShareCard.foreign('Café © ™ € ź — “ok” it’s… 3×4 Œuvre')
  end

  def test_missing_fonts_and_a_wrong_chrome_say_what_to_do
    Dir.mktmpdir do |dir|
      error = assert_raises(ShareCard::Error) { ShareCard.font_urls(dir) }
      assert_match 'yarn install', error.message
    end

    saved = ENV['CHROME']
    ENV['CHROME'] = '/nowhere/chrome'
    assert_match 'CHROME', assert_raises(ShareCard::Error) { ShareCard.chrome_path }.message
  ensure
    ENV['CHROME'] = saved
  end
end
