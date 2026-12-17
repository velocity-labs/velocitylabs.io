require_relative 'test_helper'

class SpamScreenTest < AppTest
  def test_quarantined_message_goes_to_the_spam_inbox_and_still_reports_success
    with_spam_screen(spam: true, reason: 'A vendor selling lead generation.') do
      with_fake_network { post '/contact-form', contact_params('need' => 'code-audit', 'message' => 'Want more leads?') }
    end

    assert_equal 'success', json['status']
    email = JSON.parse(@resend_requests.fetch(0).body)
    assert_equal ['spam@velocitylabs.io'], email['to']
    assert_equal '[Quarantined] Contact form from Jane Doe (Code audit)', email['subject']
    assert_includes email['html'], '<td width="25%">Quarantined:</td><td>A vendor selling lead generation.</td>'
    assert_includes email['text'], 'Quarantined: A vendor selling lead generation.'
    assert_equal({ name: 'Jane Doe', email: 'jane@example.com', message: 'Want more leads?', need: 'Code audit', topic: nil },
                 @spam_screen_calls.fetch(0))
  end

  def test_legit_message_goes_to_the_usual_inbox
    with_spam_screen(spam: false, reason: 'Asking about an audit.') do
      with_fake_network { post '/contact-form', contact_params }
    end

    email = JSON.parse(@resend_requests.fetch(0).body)
    assert_equal ['contact@velocitylabs.io'], email['to']
    assert_equal 'Contact form from Jane Doe', email['subject']
    refute_includes email['text'], 'Quarantined'
  end

  def test_message_is_delivered_when_the_screen_cannot_decide
    with_spam_screen(nil) { with_fake_network { post '/contact-form', contact_params } }

    assert_equal ['contact@velocitylabs.io'], JSON.parse(@resend_requests.fetch(0).body)['to']
  end

  def test_support_requests_tell_the_screen_what_they_are_about
    with_spam_screen(nil) { with_fake_network { post '/contact-form', contact_params('app' => 'nocturnal') } }

    assert_equal 'Nocturnal', @spam_screen_calls.fetch(0)[:topic]
  end

  def test_messages_bots_fail_never_reach_the_screen
    with_spam_screen(spam: false, reason: '') do
      with_fake_network { post '/contact-form', contact_params('hp-input' => 'filled') }
    end

    assert_empty @spam_screen_calls
  end

  def test_screen_is_skipped_without_an_api_key
    original = ENV.delete('ANTHROPIC_API_KEY')
    assert_nil SpamScreen.check(name: 'A', email: 'a@example.com', message: 'Hi')
  ensure
    ENV['ANTHROPIC_API_KEY'] = original if original
  end

  def test_screen_reads_the_models_verdict
    assert_equal({ spam: true, reason: 'Selling SEO.' },
                 with_fake_answer(:end_turn, '{"verdict":"spam","reason":"Selling SEO."}') { screen })
    assert_equal({ spam: false, reason: 'Wants an MVP.' },
                 with_fake_answer(:end_turn, '{"verdict":"legit","reason":"Wants an MVP."}') { screen })
  end

  def test_screen_gives_up_on_anything_unexpected
    assert_nil with_fake_answer(:refusal, '') { screen }
    assert_nil with_fake_answer(:end_turn, 'not json') { screen }
    assert_nil with_fake_answer(:end_turn, '{"verdict":"maybe","reason":""}') { screen }
    assert_nil with_fake_client(-> { raise Anthropic::Errors::APIConnectionError.new(url: nil, request: nil) }) { screen }
  end

  private

  def screen
    SpamScreen.check(name: 'A', email: 'a@example.com', message: 'Hi', need: nil, topic: nil)
  end

  def with_fake_answer(stop_reason, text, &)
    block = Struct.new(:type, :text).new(:text, text)
    response = Struct.new(:stop_reason, :content).new(stop_reason, [block])
    with_fake_client(-> { response }, &)
  end

  # A client whose messages.create runs the given lambda, with a key set
  def with_fake_client(create)
    messages = Object.new
    messages.define_singleton_method(:create) { |**_| create.call }
    client = Struct.new(:messages).new(messages)
    original_client = SpamScreen.method(:client)
    original_key = ENV['ANTHROPIC_API_KEY']
    ENV['ANTHROPIC_API_KEY'] = 'sk-test'
    SpamScreen.define_singleton_method(:client) { client }
    yield
  ensure
    SpamScreen.define_singleton_method(:client, original_client)
    ENV['ANTHROPIC_API_KEY'] = original_key
  end
end
